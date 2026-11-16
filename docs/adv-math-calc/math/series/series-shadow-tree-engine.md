# SERIES SHADOW TREE (`SST`) — AST-ALIGNED SERIES-EXPANSION / SUMMATION TRAVERSAL, TRUNCATION-ORDER AND CONVERGENCE-REGION TRACKING, REGEX-DRIVEN RULE MATCHING, LADDER PLANNING & ASYNC CERTIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Series Shadow Tree (SST)**. It is the series analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST") and the sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST") and the Limit Shadow Tree ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), "LST"); IST and LST are the finished second and third models for the section numbering used here. It is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`SstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment, statement and accumulation loop inside every function and class** in which a **series expansion** (Taylor, Maclaurin, Laurent, Puiseux, Fourier, orthogonal, asymptotic, Dirichlet, Lambert, hypergeometric, q-series, matrix/operator series), an **infinite or finite summation**, an **infinite product**, a **summability value** or a **convergence decision** is requested, **matches** each node against the **Series Tree** rule catalog ([`series-tree-container.md`](./series-tree-container.md), which indexes all 1327 entries of [`series.md`](./series.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** three ladders (expansion, summation, convergence tests) with exact truncation-order accounting, and produces **series plans** whose every result carries a **region of convergence** (disc, annulus, half-plane, sector, interval, operator ball), a **status** (convergent, formal, asymptotic, summable), a **truncation order**, a **remainder bound** and a **verification stamp**.
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing `series.md` with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (exact rational arithmetic for coefficients, `decimal` for the asymptotic example, direct summation for tails); nothing in this specification was compiled or run.
- **NOTE**: The classification columns of section 5.4 (`tay`, `named`, `rconv`, ...) are a **heuristic text classification** of catalog entries, not a semantic proof (same status as the `class` columns of the GST, IST and LST). Soundness never rests on them: every result is stamped (section 8.4), and no convergence claim is ever derived from a class label.

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 1511 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `27aad09c1836...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, loops that accumulate, calls into `$std::advmath` series-approx and `$std::math`. Somewhere a **series** is requested: the Taylor/Maclaurin/Laurent/Puiseux expansion of an expression at a point or at infinity (`series(f, x, c, n)`, `taylor`, `laurent`; **PENDING CONVENTION**: the request spelling `$series` / `$sum` / `$prod` is not yet in the convention documents; the SST treats `series`, `taylor`, `laurent`, `puiseux`, `asymptotic`, `summation`, `nsum`, `fourier_series`, `$eval("sum_(...) ...")` and the catalog's own `sum_(n=a..b)` / `prod_(...)` text as the request heads, see section 6.7), the **value of an infinite series** with its convergence verdict, a **finite sum** in closed form (including a **loop that accumulates**), the **Fourier or orthogonal coefficients** of a function, the **radius or region of convergence**, a **summability value** of a divergent series, an **asymptotic expansion**, a **matrix or operator series**. Evaluating that dynamically (a general-purpose series routine run at every call) costs search time at run time, repeats symbolic work (every `exp(sin(x))` re-derives the same jet), and may return a truncated polynomial with no statement of its order, or the sum of a divergent series as if it converged. A **compile-time shadow tree** does the matching and technique search *once per function*, caches the certified result and lets every later call execute a precomputed plan: a coefficient program with its region and truncation order, a closed form with its convergence verdict, or a certified numeric enclosure.

The defining difference from differentiation, integration and limits: **a series result is a pair of objects that can disagree about their truth.** The *coefficients* are exact algebra; the *claim that the series represents the function* (convergence, and where) is analysis, and the two fail independently: a formal series may have every coefficient right and no point of convergence (`sum n! x**n`, radius 0); an asymptotic series may be useful and divergent at every point; a truncated polynomial is only meaningful together with its **order** and **remainder**. The SST therefore plans *decisions* (which expansion route, which convergence test, closed form versus numeric enclosure) and carries *conditions* (truncation order, region or annulus or sector, status `Convergent`/`Formal`/`Asymptotic`/`Summable`, interchange guards for term-by-term operations) with every result. A **formal result never carries a convergence claim** and an **inconclusive test is a labelled outcome**, never a guess.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong or unqualified series** | every result is stamped (coefficient re-check, point check against the direct value, rigorous enclosure, or exact certificate); truncation order, region, status and remainder travel with it (8) |
| 2 | **Fast** | exact `O(1)` perfect-hash table lookup first; jets (truncated series) propagated bottom-up with `O(N)` sums and `O(N**2)` products/exponentials; regex only for fusion/family/text patterns; ladders ordered by cost (6, 7, 9) |
| 3 | **Honest about the boundary** | `ConvKind` is `Absolute`, `Conditional`, `Divergent`, `Inconclusive` or `FormalOnly`; the closed-form decision boundary (Gosper, Zeilberger, residue sums) is stated exactly in 7.10; `Inconclusive` is never reported as divergent and numeric partial sums never decide convergence (7.9) |
| 4 | **Low compute** | hash-consed CSE of series sub-expressions, one high-order jet answers every lower-order request, memoized series DAG, shared prefixes across call sites, accumulation loops replaced by closed forms (9) |
| 5 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 6 | **Exhaustive** | every series-requesting construct class in 5.1 is handled; every one of the 23 catalog chapters is bound in 5.4 |
| 7 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16031..E16038`; budgets on every search loop (7.1 termination guard, `order_max`) |
| 8 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic PRNG seeds for point checks and Monte Carlo, no completion-order dependence (12.6) |

## 1.3 Where the SST sits

New compile phase **5.8 "Series Shadow"** (**PENDING CONVENTION**: phase number proposed; the GST occupies 5.5, the IST 5.6, the LST 5.7; sibling engines written in parallel may propose the same number, resolved when the engines are adopted) between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, shapes and constants known) and runs again after monomorphization for generic functions (one SST per instantiation, like VIR). It **needs** the derivative GST (independent coefficient re-checks `f^(n)(c)/n!`, term-by-term differentiation), the limits engine (ratio/root limits, leading asymptotic terms, Abel limits), the residue engine (nearest singularities, Laurent principal parts, residue sums), the integral engine (Fourier/orthogonal coefficient integrals, integral-test tails, Euler-Maclaurin integral term, Borel integral) and the functional-approximation tree (Pade/Shanks/Chebyshev with certified error). It is **needed by** the IST (rung 15: term-by-term integration, `integral x**x`), the LST (rung 7: expansions to order `m` with the first non-vanishing coefficient), the sequences engine (summability, partial sums), the transform engines (Z-transform as a generating function, Mellin/Dirichlet asymptotics) and the residue engine (Laurent coefficients): the engines reference each other's summaries, never each other's internals.

| # | Phase (compilation-engine section 1.4) | SST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | provides node types, constants, `$const` values, parameter ranges, integer-valued index detection |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields read by a summand; loop-accumulator purity) |
| 5.5 | Gradient Shadow (GST) | peer: coefficient re-checks, termwise derivatives |
| 5.6 / 5.7 | Integral / Limit Shadow | peers: coefficient integrals and tails / limits of terms and ratios |
| **5.8** | **Series Shadow (this spec)** | **build SST, match rules, region analysis, ladder plans, verify** |
| 6 | Decorator/macro expansion, monomorphization | re-key SST per instantiation |
| 7 | VIR construction | consumes the plan: emits `ser.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted coefficient programs, closed forms and summation kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `SER_*` ops and summation kernels (12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    SST["Series Shadow Tree<br/>(SoA, same ids, jets)"]
    ST["Series Tree<br/>(rule catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Ladders X / Y / Z<br/>(plan + cost model)"]
    PEERS["Peer engines<br/>deriv GST / integral / limits / residues / sequences / PF / func-approx / transforms"]
    PLAN["SeriesPlan<br/>(coefficient program or closed form + region + order + remainder + stamp)"]
    VIR["VIR ser.* / Tier-1..3 JIT"]

    SRC --> AST --> SST
    ST <--> SST
    RX <--> SST
    SST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "SST" adds on top of existing pieces

| Existing piece | What it already provides | What the SST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel series-oriented annotation tree (request kind, center, summation index, jet, region) |
| Series Tree (`series-tree-container.md`) | rule lookup by head/shape, rule programs, `SeriesEmitter` / `PadeAccel` contract | the **traversal that asks the right question for every node**, series algebra with exact truncation tracking, region/annulus/sector propagation, the convergence-test ladder, closed-form summation decisions, verification, cross-engine hand-offs |
| Derivative GST | derivative plans | independent coefficient checks; termwise differentiation under stated guards |
| Integral / Limit Shadow Trees | integrals, limits | term-by-term integration partner; ratio/root/leading-term provider |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **expression-pattern automaton** and the `$eval` series lexer (`sum_(n>=1)`, `..`, `!!`, `_pF_q`) |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **SST** | Series Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *series-region* node |
| **Request** | A node asking for a series result: kind (expansion, Laurent, Puiseux, asymptotic, Fourier/orthogonal, Dirichlet/Lambert, hypergeometric/q, operator, infinite sum, finite sum, product, summability, reversion, convergence decision), expansion variable(s), center, order or tolerance, wish (`Symbolic`, `Value`, `Both`) |
| **Series region** | The sub-DAG below a request: all nodes that depend on the expansion variable or on a summation index. Only region nodes get an `SstNodeHot` record |
| **Jet** | A truncated series attached to a node: coefficient program, valuation, ramification, truncation order, status; the unit of bottom-up series algebra (7.3; Taylor-mode AD, catalog rule 1278) |
| **Truncation order** `m` | The jet is exact through exponent `m - 1` and unknown from `z**m` on (`O(z**m)`); `m = INF` marks an exact (polynomial or closed-term) series. **Relative precision** `m - v` (valuation `v`) is the number of known coefficient slots |
| **Region** (`SrsRegion`) | Where the series represents the function: open disc, annulus, entire plane, half-plane (Dirichlet), sector (asymptotic), real interval (Fourier/orthogonal), operator ball; with boundary behaviour and an `exact` flag (true radius) versus lower bound |
| **Status** | `Convergent` (analytic representation), `Formal` (coefficients only, no convergence claim), `Asymptotic` (Poincare sense, sector), `Summable(method)` (value assigned by a regular method, not convergence) |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `V/C/N/L/A/E/P/R/H/G/Z/F/S/Q/M/U/D`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `x/(e**x - 1)`, `sin(x)/x`, `(-1)**n/(2n+1)`) as one catalog leaf or rule instance |
| **Ladders X / Y / Z** | Fixed cost-ordered technique lists: **X** expansion (7.1-7.7, 7.13-7.15), **Y** summation and summability (7.10-7.11), **Z** convergence tests (7.9); each rung returns a certified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`SeriesPlan`)** | Execution-ready description: coefficient program / closed form / summation kernel, region, truncation order, remainder bound, status, stamp |
| **Stamp (`SrsStamp`)** | Verification evidence: `Tabulated`, `CoefficientChecked`, `PointChecked`, `Certified`, `Certificate`, `ProvenDivergent`, `Unverified` (8.4) |
| **Guard (`TermwiseCert`)** | The interchange hypothesis that licenses a term-by-term operation (uniform convergence, dominated convergence, absolute convergence for rearrangement, Mertens for Cauchy products) (7.12) |
| **Summary (`FunctionSeriesSummary`)** | Interprocedural abstraction of a function used inside a series expression or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `SST` annotation arrays and jets, (2) `FunctionSeriesSummary`, (3) one `SeriesPlan` per request, (4) emitted code (VIR / bytecode / coefficient and summation kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: SrsReqKind : u8 {
    None = 0, Taylor = 1, Laurent = 2, Puiseux = 3, AsymptoticPoint = 4, AsymptoticInf = 5, Fourier = 6, Orthogonal = 7,
    DirichletSeries = 8, LambertSeries = 9, Hypergeometric = 10, QSeries = 11, OperatorSeries = 12,
    InfiniteSum = 13, FiniteSum = 14, PartialSums = 15, Product = 16, Summability = 17, Reversion = 18,
    Convergence = 19,        # decision only: does it converge, absolutely or conditionally, and where (radius/region)
    Generating = 20,         # ordinary / exponential generating function of a sequence, coefficient extraction
    Multivariate = 21        # several expansion variables
}

$enum: SrsNodeKind : u8 {
    Constant   = 0,   # no dependence on the expansion variable or the summation index: factors out
    Variable   = 1,   # depends on an expansion variable z
    Summand    = 2,   # depends on a summation index n (integer-valued, active inside a sum)
    Parameter  = 3,   # depends on a $param field or a symbolic parameter, not on z or n
    PiecewiseS = 4,   # abs, sign, max, min, floor, ternary, piecewise: expand per piece / one-sided
    Discrete   = 5,   # integer / boolean / index outside any sum: never expanded
    Distribution = 6, # delta, Heaviside, PV kernel: only distributional results
    Opaque     = 7    # foreign / unknown callee without summary: needs @ser_rule or numeric fallback
}

$enum: SrsMatchSource : u8 {
    None = 0, PhfExact = 1, RegexFusion = 2, RegexText = 3, NamedClass = 4, Structural = 5, UserRule = 6,
    Handoff = 7,          # result came from a peer engine (integral, limits, residues, sequences, PF, transforms)
    Numeric = 8           # certified numeric enclosure, flagged
}

$enum: SrsTechnique : u8 {                       # ladder rungs; section 7
    # ladder X (expansion)
    Table = 0, Algebra = 1, TermByTerm = 2, Holonomic = 3, Singularity = 4, Reversion = 5, LaurentPuiseux = 6,
    OrthExpansion = 7, Asymptotic = 8, NumericX = 9, OperatorSeries = 10,
    # ladder Y (summation)
    TableY = 16, Telescoping = 17, Gosper = 18, PowerTrick = 19, ResidueSum = 20, HypergeoThm = 21, EulerMaclaurin = 22,
    TransformSum = 23, Acceleration = 24, Summability = 25, NumericY = 26,
    None = 255
}

$enum: SrsConvTest : u8 {                        # ladder Z, section 7.9
    NthTerm = 1, TableSeries = 2, Comparison = 3, Ratio = 4, Root = 5, Integral = 6, Raabe = 7, BertrandRatio = 8, Gauss = 9,
    KummerCondensation = 10, Alternating = 11, DirichletAbel = 12, Numeric = 13, None = 0
}

$enum: ConvKind : u8 { Absolute = 0, Conditional = 1, Divergent = 2, Inconclusive = 3, FormalOnly = 4, NotApplicable = 5 }
$enum: SeriesStatus : u8 { Convergent = 0, Formal = 1, Asymptotic = 2, Summable = 3 }
$enum: SrsRegionKind : u8 { Disc = 0, Annulus = 1, Entire = 2, HalfPlane = 3, Sector = 4, RealInterval = 5, OperatorBall = 6, Point = 7, Empty = 8 }
$enum: SrsBoundKind : u8 {
    None = 0, Lagrange = 1, CauchyMajorant = 2, GeometricTail = 3, Alternating = 4, IntegralTail = 5, Comparison = 6,
    EulerMaclaurin = 7, FirstOmitted = 8, Watson = 9, Stieltjes = 10, Gevrey = 11
}
$enum: SrsStampKind : u8 { Unverified = 0, Tabulated = 1, CoefficientChecked = 2, PointChecked = 3, Certified = 4, Certificate = 5, ProvenDivergent = 6 }
$enum: SrsWish : u8 { Symbolic = 0, Value = 1, Both = 2 }
$enum: TruncPolicy : u8 { Exact = 0, FixedOrder = 1, ByTolerance = 2, Adaptive = 3 }     # 8.3

$enum: SrsFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, HasPole = 16, HasBranch = 32, FromText = 64,
    Even = 128, Odd = 256, Entire = 512, Alternating = 1024, Positive = 2048, Hypergeometric = 4096, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: SstNodeHot {
    u32 rule;            # Series Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # SrsNodeKind
    u8  match_source;    # SrsMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # SrsFlag bitset
    u8  technique;       # SrsTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: SstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 inner_node;      # inner function g(z) recorded by a composition fusion
    u32 jet_slot;        # index into the jet arena (0xFFFFFFFF = none)
    u16 guard_note;      # DomainGuard id from the Series Tree, if any (radius / region annotation of the leaf)
    str note;            # human-readable match/ladder trace (--emit=ser-trace only)
}

$struct: SrsRegion {     # where the series represents the function
    u8  kind;                        # SrsRegionKind
    f64 center_re; f64 center_im;    # expansion center (or 0 for Fourier / sector origin)
    f64 r_in; f64 r_out;             # Disc: r_in = 0; Annulus: r_in < r_out; Entire: r_out = INF; HalfPlane: Re(s) > r_out (abscissa)
    u8  open_in; u8  open_out;       # 1: boundary excluded
    u8  exact;                       # 1: r_out is the TRUE radius (singularity found / catalog row); 0: guaranteed lower bound only
    f64 sector_lo; f64 sector_hi;    # Sector: arg range of validity (asymptotics); Stokes rays below
    $arr[f64] stokes_rays;           # arguments where subdominant coefficients jump (flagged, never crossed silently)
    $arr[f64] boundary_theta; $arr[u8] boundary_status;   # points on |z - c| = r_out: 0 diverges, 1 conditional, 2 absolute, 3 unknown
    f64 abscissa_c; f64 abscissa_a;  # Dirichlet series: conditional / absolute abscissa (HalfPlane)
    $arr[u32] singular_nodes;        # AST nodes / catalog leaves that created each limiting singularity (diagnostics)
}

$struct: SrsRemainder {
    u8  kind;            # SrsBoundKind
    i32 n_from;          # first omitted index: the bound covers |S - S_(n_from - 1)|
    f64 bound;           # value of the bound at the stated evaluation point or uniformly on the stated subregion
    u8  rigorous;        # 1 only if every hypothesis of the bound is PROVED (including the eventual-inequality threshold N0)
    u8  n0_proved;       # 1: the index from which the majorant/monotonicity holds was established, not assumed
    u32 expr;            # symbolic bound handle (0 if numeric only)
}

$struct: SrsStamp {
    u8  kind;            # SrsStampKind
    u8  n_points;        # check points used (0 unless PointChecked)
    f64 max_rel_err;     # worst observed relative error of the stamp check
    u32 peer_plan;       # derivative / integral / limit plan handle used by the stamp (0 = none)
    u64 seed;            # deterministic seed (node id, plan hash) for the sample points
}

$struct: SrsSeries {     # a jet: the unit of series algebra (7.3)
    u32 center_expr;     # expansion center (0 = 0; INF for expansions at infinity)
    i32 valuation;       # lowest exponent with a possibly non-zero coefficient (negative for Laurent)
    u16 ramification;    # Puiseux index e >= 1: exponents live in (1/e) Z
    i32 trunc_order;     # known through exponent trunc_order-1; I32_MAX = exact (finite or closed-term)
    u8  status;          # SeriesStatus
    u8  prog_kind;       # 0 Explicit (rational/symbolic list), 1 ClosedTerm a_n(n), 2 Recurrence (holonomic) + initial values, 3 Generating (algebraic / D-finite equation)
    u32 coeff_prog;      # handle of the coefficient program
    u32 n_known;         # number of stored coefficients (<= trunc_order - valuation)
    SrsRegion region;
    SrsRemainder rem;
}

$struct: SrsStep {       # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;     # status: 0 applied, 1 reduced, 2 handoff, 3 passed, 4 inconclusive
    u8 conv_test;        # SrsConvTest for ladder Z steps
    u32 child_request;   # request id of the reduced sub-request (or 0)
}

$struct: SeriesResult {
    u32 expr;                       # handle of the closed-form expression (0xFFFFFFFF for coefficient-only / numeric-only)
    SrsSeries series;               # jet (valuation, order, region, status) when the result is a series
    u8 conv;                        # ConvKind (infinite sums / convergence requests)
    u8 closed_decided;              # 0 undecided, 1 closed form exists, 2 proved no hypergeometric closed form (7.10)
    SrsStamp stamp;
    f64 value; f64 err_bound;       # numeric value + bound (NaN when symbolic only)
    u8 err_is_rigorous;             # 1 only for bounds from SrsRemainder.rigorous = 1
    $arr[SrsStep] trail;            # technique trail (deterministic order)
}

$struct: SeriesPlan {
    u64 plan_hash;                  # content hash of (def, request, wish, policy, order, rules_sha, O-level)
    u8  req_kind;                   # SrsReqKind
    u32 n_results;
    $arr[SeriesResult] results;     # post-order; the last one answers the request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: FunctionSeriesSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  term_class;                 # if the function is used as a summand / expansion argument: class tag (H hypergeometric, G geometric, A analytic, ...)
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST: all SST arrays are *parallel arrays over region-dense indices*. The build step assigns each series-region node a dense index (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region), so memory scales with the sum of expression sizes, not with the AST. `SstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `SrsSeries` jets live in a **jet arena** (coefficient programs are pooled and hash-consed, so `sin(x)` is one program however often it occurs); `SeriesResult` records are sparse (one per request plus one per reduced sub-request).

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; assign `node_kind` relative to each request's expansion variables and summation indices; `height`; hash-cons id | per function | SST skeleton, `ExprDag` view |
| B | **Match** | For each series-region node: Series Tree PHF -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Region** | Singularity set, radius/annulus/sector analysis, convergence class of sums, summand class (`H`, `G`, `Z`, alternating), boundary behaviour (7.2, 7.9) | per request (interval arithmetic + peer hand-offs) | `SrsRegion`, `ConvKind` hints |
| D | **Plan** | Ladders X / Y / Z with cost model and budgets (7, 9); jets propagated bottom-up with truncation tracking; reduced sub-requests; hand-offs | per request (tasks) | `SeriesPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): independent coefficient recomputation, point checks against the direct value, rigorous enclosures, exact certificates | per result | stamped `SeriesResult`s |
| F | **Emit** | Instantiate rule programs through `SeriesEmitter` / `PadeAccel` into VIR / bytecode / summation kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` result unless `SstConfig.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

## 4.2 Stage A — iterative post-order traversal

```
visit(root_fn_body):
    stack <- [(root, state=Enter)]
    while stack not empty:
        (n, st) <- pop
        if st == Enter:
            push (n, Exit); push children of n in reverse order as Enter
        else:                                     # Exit: all children classified
            classify(n)                           # node_kind (per active variable set), hash-cons id, height = 1 + max(child heights)
            if is_request(n): open_request(n)     # records vars, center, order/tol, wish, policy; marks its sub-DAG as region
```

- **No recursion** (deep generated expressions cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`. Equal sub-expressions get one id: the basis for CSE and jet sharing (9.3), for the memoized series DAG (`SeriesMemoCache`) and for the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the catalog's key32, which is FNV-1a of the whitespace-free expression text; the container reproduces it, *computed*: 0 mismatches over the 1327 leaves): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `a**x -> exp(x*ln(a))` for constant `a`, `sec/csc/cot/sech/csch/coth -> reciprocal`, `(-1)**n -> alt(n)` (kept as a distinct sign head for the alternating-series tests), `C(n, k)`, `(a)_n`, `n!`, `(2n)!!` -> `gamma` / Pochhammer normal forms for the hypergeometric-term detector (class `H`), associative-commutative operands sorted by hash-cons id. Both the catalog and the program text pass through the same canonicalizer, so `x/(e**x - 1)` and `x/(exp(x)-1)` are one key.
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `x#k`. A summation index bound by a `sum`, a `$for` accumulation or a request is a fresh *bound* variable and cannot be captured by an outer `n`.
- **Variable sets**: a request names its expansion variables `V = {z}` (or `{x, y, ...}` for `Multivariate`) and, inside sums, its summation indices `N = {n}`. A node is `Variable` if it depends on a member of `V`; `Summand` if it depends on a member of `N`; `Parameter` if it depends only on other varying symbols (a `$param` field, a symbolic coefficient); `Constant` otherwise. This is the series analogue of the GST's *active input* split, recomputed per request. A node depending on both `V` and `N` (the general term `x**n/n!`) is `Summand` with the `Variable` flag, and is the object whose **radius of convergence in `V`** the region stage computes.

## 4.3 Statements and assignments

| Source form | SST handling |
| :--- | :--- |
| `y <- series(f, x, c, n);`, `y = ...;`, `e -> y;`, chained `a <- b <- e;` | one definition `y#k := request`; the plan result (jet) is bound to `y#k`; later uses of `y#k` as an argument are `Constant` (or a jet operand, 7.3) |
| `(a, b) <-- (series(f, x, 0, 6), sum(g, n, 1, $inf))`, `-->` | arity-checked parallel definitions; the requests are independent tasks and share CSE and jets |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `s += term(n)` inside a loop | **accumulation**: the loop is a `FiniteSum` / `PartialSums` request over the loop index (4.4); outside a loop it is plain arithmetic |
| `+++` cumulative sum | a `PartialSums` request: the partial-sum sequence `s_n`, planned like `FiniteSum` with the upper limit symbolic (so `sum_(k=1..n) k**2 -> n(n+1)(2n+1)/6` is a closed-form *function of n*, not a loop) |
| `++ / --` | `Discrete` |
| assignment into a place (`a[i] <- series(...)`) | the request is hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time (coefficient program, closed form, or certified enclosure) when its inputs are constants; the value is folded only when the stamp is `Certified`, `Certificate` or `Tabulated` |

## 4.4 Control flow

| Construct | SST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside an expanded expression** | `PiecewiseS`: the planner finds the breakpoints (where the predicate changes), expands each piece separately about the center when the center is interior to a piece, **one-sided** (`x -> c+`, `x -> c-`) when the center is a breakpoint (`abs(x)` has the one-sided expansions `+x` and `-x`, no two-sided Taylor series), and reports the region of each piece |
| `$if` around a request | planned once per branch; both plans cached; the runtime picks one |
| `$switch` / `$match` on the expression | arm-wise split as for `$if`; arms with unreachable guards are dropped |
| `$loop`, `$for`, `$while`, `do..while` with accumulation `s += term(i)` / `s = s * factor(i)` / `s = s + a*s_prev` | **accumulation recognition**: if the loop is a counted `$for i in lo..hi` whose body is pure (no I/O, no aliasing writes, the accumulator read only by the update) and `term` depends on `i` and loop invariants only, the loop **is** a finite sum (product) request; the planner asks ladder Y (telescoping, Gosper, Faulhaber, geometric, hypergeometric theorems) and, on a closed form, **replaces the loop** by the closed form (strength reduction) guarded by `lo <= hi + 1`; `$while` / data-dependent bounds are not accumulation requests; a linear recurrence update `s = a*s + b(i)` is a first-order recurrence handled by the sequences engine (10.5) |
| loop **containing** a request | **loop-invariant** request hoisted; **loop-variant** request with the loop variable as a parameter planned once as a *parametric* series `S(t)` (coefficients symbolic in `t`, region piecewise in `t`) |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan (an accumulation loop with an early `$break` is not a sum request) |
| `$yld` generators | a request inside a generator is planned once; each resume re-evaluates with new parameters; a generator yielding partial sums is a `PartialSums` request |
| `$try / $catch / $finally`, `$defer` | `SrsError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; a series inside a stage is planned with the stage's own SST; no series crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is expanded or summed:
1. *Intrinsic / library function* with a catalog leaf (`exp`, `sin`, `erf`, `Gamma`, `J_nu`, `Li_s`, ...) -> matched by section 6 (`PhfExact` or `NamedClass`); its jet is the leaf's coefficient program composed with the argument's jet (7.3).
2. *User function* `series(f, x, c, n)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget` (reuses VIR inliner heuristics), else summarized (`FunctionSeriesSummary`): a body with control flow becomes `PiecewiseS`, a body with loops/mutation/foreign calls becomes `Opaque`, **except** a body that is a linear recurrence or a linear ODE with polynomial coefficients, which is expanded by the `Holonomic` rung (7.1, rung X4) through the sequences engine.
3. *Recursive function (SCC)* -> never expanded symbolically (no finite expression) unless it matches the holonomic pattern; otherwise `NumericX` with the call as the evaluated kernel (Taylor-mode jets through the call graph, catalog rule 1278); summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@ser_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the numeric ladder flagged `Numeric`, else error `E16031`.

**Classes (`$cls`).** `$param[...]` fields (and `$pbuf`, `$preg`, ...) read by an expression are **`Parameter`** nodes: coefficients are symbolic in them and the **region becomes piecewise in the parameters** (`exp(x)/(1 - a*x)` has radius `1/|a|`, infinite at `a = 0`): the plan stores the radius as a *program of the parameters* plus the case split, never a number valid for one `a`. The class summary records `d result / d field` availability. Each `$mtd` gets its own SST/summary keyed by `(impl, method, instantiation)`. A `ClassSeriesSummary` unions the requests of all methods. Virtual dispatch uses the concrete summary when devirtualized; otherwise the call site uses the conservative union of the overriding methods' `depends_on_param` and plans each override separately. Non-parametric fields are `Constant`.

## 4.6 Equations and implicit constructs

| Construct | SST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Implicit function `F(x, y) = 0` near a regular point | series of `y(x)` by Lagrange-Burmann / Newton iteration; at a singular point Newton polygon -> Puiseux branches (7.5) | rules 398, 401, 949-951 |
| Inverse of a series `y = f(x)`, `f'(0) != 0` | Lagrange inversion (7.4) | rules 6, 396-400 |
| Generating functions, recurrences `a_(n+1) = r(n) a_n` | ordinary/exponential generating function; recurrence -> holonomic expansion; radius from the recurrence by Poincare-Perron / ratio limit (limits engine) | rules 954-956 (P10.C01) |
| Series solutions of ODEs (Frobenius, Picard, Taylor method) | **not planned by the SST**: recognized (catalog rows P13.C02, rule 1300-1301) and handed to the diffeq solver; the SST supplies the coefficient recurrence jets | rules 1300-1301 |
| Matrix functions `f(A)`, `exp(t*A)`, resolvents | operator series (7.13): convergence by spectral radius or norm; closed forms by Cayley-Hamilton / Jordan / eigen decomposition (matrix engine) | P12.C01 |
| Stochastic series (Karhunen-Loeve, Wiener chaos, Edgeworth) | `OrthExpansion`-like requests with `L**2` convergence (7.13); status `Convergent` only in the stated norm | P13.C01 |
| Integral transforms expressed as series (Z-transform, Mellin-Dirichlet) | transform hand-offs (10.8) | P10.C02, rules 1008, 1011 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the SST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant coefficient / factor | `Constant` | none |
| identifier equal to an expansion variable | the variable `V` (jet `z`) | `Variable` | none (class `V`) |
| identifier equal to a summation index | the index `N` | `Summand` | none (class `N`) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | jet sum; region = intersection; order = min (7.3) | `Variable` | `Sum`, linearity |
| `a * b` | jet (Cauchy) product; order rule 7.3; region = intersection | `Variable` | rules 5, 389, 957 |
| `a / b` | jet quotient `a * (1/b)`; region also excludes the nearest zero of `b` (singularity analysis) | `Variable` | rules 390-391, 404 |
| `a ** b` | constant exponent: Miller power recurrence (rule 393) or binomial leaf; variable exponent `exp(b ln a)` | `Variable` | rules 393-395, row 16 |
| `a // b`, `a % b`, bit/shift/compare/logical | `Discrete` unless inside a predicate | `Discrete` | none |
| `x as T`, `abs`, `sign`, `max`, `min`, `floor`, `ceil`, `round`, ternary, `$match` | piecewise; one-sided at breakpoints | `PiecewiseS` | section 4.4 |
| `f(args)`, `obj.m(args)` | library function or user callee | by callee | 4.5, section 6 |
| `x \|> f \|> g` | composition `g(f(x))`: jet composition with order rule (7.3), region rule `Radius of a Composite` (rule 403) | `Variable` | rules 392, 403 |
| `series(...)`, `sum(...)`, `prod(...)`, `$eval("sum_(...) ...")`, catalog text | **a request** | request | 6.6, 6.7 |
| `integrate(...)`, `limit(...)` as an operand | opaque operand until the peer plan arrives (`$handle`); expanded through the peer's own series hand-off when analytic | by value | 10.2, 10.3 |
| `A @ B`, `$einsum`, `$eigval`, `$diagconv` | matrix-valued: operator series (7.13); `$diagconv` of two coefficient arrays is the Cauchy product | `Variable` (matrix-valued) | P12.C01, rule 5 |
| `(a, b, c)` tuple | vector-valued (componentwise) | `Variable` | structural |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the SST adds no statement kinds, it only recognizes **where a request sits** (including accumulation loops) and what it depends on. `$jump` regions are not hoisted (the request stays in place, planned independently).

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.8) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Series strings in the catalog dialect (`sum_(n=0..inf) x**n / n!, \|x\| < 1`) | regex lexer path; the trailing `, <region>` clause is parsed as a region annotation (6.6) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the SST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of `series.md` / the Series Tree

*Computed*: classification of the 1327 catalog leaves (969 table rows + 358 rule lines) by chapter/group and the text of the entry (heuristic, applied by the generator; the two `General` groups of P02.C02 and P03.C01, 27 rows, are classified by keyword):

- **rule classes** (358): `rcore` 18 (P01.C01, P02.C01), `rconv` 52 (convergence tests), `ralg` 16 (series algebra, Lagrange), `rhyp` 17, `rfour` 66 (Fourier + orthogonal), `rlaur` 21 (Laurent/Puiseux/formal), `rdir` 19, `rasym` 21, `rsumm` 32, `rmat` 38, `rstoch` 58 (stochastic series 27 + ML/numerical-analysis series 31): structural combinators and theorems invoked by the ladders (`Structural`, never by shape).
- **row classes** (969): `tay` 210 (Taylor/Maclaurin tables with radii), `alg` 44 (products, compositions, reversion: computed by power-series arithmetic), `conv` 82 (series with decided convergence), `named` 200 (zeta/eta/beta, Euler sums, pi/log/exp series, Faulhaber and finite sums), `hyp` 60 (pFq special cases, identities), `qser` 54 (partitions, q-binomial, Lambert, theta, Eisenstein), `four` 35 (waves, kernels, Parseval), `orth` 67 (polynomial tables and expansions), `laur` 46 (Laurent, Puiseux, generating functions), `dir` 43 (Dirichlet series, Euler products), `asym` 31 (Stirling, erfc, Ei, Debye), `summ` 28 (divergent series with assigned values), `mat` 27 (matrix identities), `stoch` 17, `mlnum` 25.
- Rows split by shape (*computed*, heuristic): **502 flat-matchable** (the expression text is a mathematical expression: reached by PHF/regex) and **467 name/description-shaped** (`Bernoulli Numbers EGF`, `T_5(x) (Chebyshev, first kind)`: reached by `name-*` patterns and the binding table of 6.7); **303 rows carry an explicit region/radius annotation** in the result text (`|x| < 1`, `all x`, `Re(s) > 1`, `0 < |z| < 1`), which becomes the leaf's `DomainGuard` and the default `SrsRegion` of an instantiated result; 72 rows are annotated *entire*.
- Rules (358) are structural and are dispatched by operator kind or request head; the rules that state a **theorem with hypotheses** (tests, Tauberian theorems, convergence criteria) additionally provide the *guard predicates* of 7.9, 7.11, 7.12 (the hypothesis text is compiled into a guard, never trusted as satisfied).

Reached by **automatic matching**: 502 flat-matchable rows plus 358 structural rules; reached by **name/binding**: 467 rows. Nothing is reached "by guessing".

| branch | chapter | leaves | rule | row | flat | name | region | classes | how the SST reaches them |
|:---|:---|---:|---:|---:|---:|---:|---:|:---|:---|
| P01.C01 | Core Series & Summability Rules | 12 | 12 | 0 | 0 | 0 | 0 | rcore 12 | rungs: algebra, term-by-term, Abel, Cesaro/Borel/Euler, E-M (`Structural`) |
| P01.C02 | Power, Taylor, and Maclaurin Series Table | 30 | 0 | 30 | 26 | 4 | 28 | tay 30 | ladder X1 table lookup (`PhfExact` + `RegexFusion`), shifts/rescalings (7.2) |
| P02.C01 | Complex, Spectral & Asymptotic Series Rules | 6 | 6 | 0 | 0 | 0 | 0 | rcore 6 | Laurent, Fourier, orthogonal, Poincare rules (`Structural`) |
| P02.C02 | Laurent, Fourier, and Asymptotic Series Table | 10 | 0 | 10 | 2 | 8 | 1 | laur 3, four 4, asym 3 | X1 table (Laurent annuli, waves, asymptotics) by regex/name |
| P03.C01 | Advanced Series Rules & Expansions | 17 | 0 | 17 | 0 | 17 | 3 | dir 4, qser 5, hyp 1, mat 3, summ 1, stoch 3 | X1/Y1 table by name: Dirichlet, Lambert, pFq, q, operator, chaos rows |
| P04.C01 | Convergence Tests and Theorems | 134 | 52 | 82 | 79 | 3 | 8 | rconv 52, conv 82 | convergence ladder Z (7.9): 52 test rules + 82 decided series |
| P05.C01 | Elementary Functions: General Terms | 78 | 0 | 78 | 72 | 6 | 73 | tay 78 | X1 table: elementary general terms; Bernoulli/Euler numbers |
| P05.C02 | Special Functions: Taylor Series with Radius of Convergence | 102 | 0 | 102 | 37 | 65 | 43 | tay 102 | X1 table: special functions with radii (erf, Gamma, Bessel, Airy, Li, W) |
| P06.C01 | Series Algebra and Lagrange Inversion | 60 | 16 | 44 | 24 | 20 | 43 | ralg 16, alg 44 | X2 series algebra with order tracking (7.3), reversion (7.4) |
| P07.C01 | Zeta, Eta, Lambda, and Beta Values | 69 | 0 | 69 | 44 | 25 | 5 | named 69 | Y1 named sums: zeta, eta, beta, Euler sums (+ Y5, Y7 evaluation) |
| P07.C02 | Pi, Logarithm, Exponential and Binomial Series | 68 | 0 | 68 | 34 | 34 | 3 | named 68 | Y1 named sums: pi, log, exp, binomial series |
| P07.C03 | Finite Sums, Power Sums, and Summation Formulas | 63 | 0 | 63 | 52 | 11 | 0 | named 63 | Y1-Y3 finite sums: Faulhaber, telescoping, Gosper (7.10) |
| P07.C04 | Hypergeometric Series: Definitions and Summation Theorems | 76 | 17 | 59 | 21 | 38 | 15 | rhyp 17, hyp 59 | Y6 hypergeometric theorems; pFq convergence (7.8) |
| P08.C01 | q-Series, Partitions, Theta Functions, and Eisenstein Series | 49 | 0 | 49 | 11 | 38 | 13 | qser 49 | X1/Y1 q-series, partitions, Lambert, theta, Eisenstein (7.8) |
| P09.C01 | Fourier Series Theory | 66 | 35 | 31 | 15 | 16 | 6 | rfour 35, four 31 | X8 Fourier series: coefficients via IST, convergence class (7.6) |
| P09.C02 | Orthogonal Polynomials and Orthogonal Expansions | 98 | 31 | 67 | 8 | 59 | 9 | rfour 31, orth 67 | X8 orthogonal expansions; Chebyshev/Legendre/Hermite/Laguerre (7.6) |
| P10.C01 | Laurent, Puiseux, and Formal Power Series | 64 | 21 | 43 | 18 | 25 | 15 | rlaur 21, laur 43 | X7 Laurent/Puiseux/formal/generating functions (7.5, 7.14) |
| P10.C02 | Dirichlet Series and Euler Products | 58 | 19 | 39 | 27 | 12 | 22 | rdir 19, dir 39 | Dirichlet series, Euler products, abscissae (7.8) |
| P11.C01 | Asymptotic Series and Methods | 49 | 21 | 28 | 0 | 28 | 3 | rasym 21, asym 28 | X9 asymptotic series, Watson/Laplace/saddle, Stokes (7.7) |
| P11.C02 | Summability Methods and Tauberian Theorems | 59 | 32 | 27 | 10 | 17 | 0 | rsumm 32, summ 27 | Y9-Y10 acceleration, summability, Tauberian theorems (7.11) |
| P12.C01 | Matrix and Operator Series | 62 | 38 | 24 | 14 | 10 | 4 | rmat 38, mat 24 | X11 matrix/operator series, BCH/Magnus/Dyson (7.13) |
| P13.C01 | Stochastic Series Expansions | 41 | 27 | 14 | 4 | 10 | 1 | rstoch 27, stoch 14 | X8/X9 stochastic series: KL, chaos, Edgeworth (7.13) |
| P13.C02 | Series in Machine Learning and Numerical Analysis | 56 | 31 | 25 | 4 | 21 | 8 | rstoch 31, mlnum 25 | X10/Y9/Y11 jets, stencils, Neumann, acceleration, numeric (7.15) |
| **total** | 23 chapters in 13 parts | **1327** | **358** | **969** | **502** | **467** | **303** | | |


The `tay` rows carry the **expression -> coefficient program + region** pair that ladder X1 instantiates (the result text `sum_(n=0..inf) x**n / n!, all x in C` is parsed into the closed term `1/n!` and the annotation *entire*). The `named` rows (200) are **values** (`zeta(2) -> pi**2/6`) and serve ladder Y1 and as **test oracles** for Y2-Y8: a plan that derives a different value for a catalog sum is a stamp failure (8.4). The `conv` rows (82) are decided series (`sum n!*x**n -> radius 0`) used as terminal answers of ladder Z and as regression oracles for the tests of 7.9. The 17 + 10 `General` rows whose class is assigned by keyword (`dir`, `qser`, `mat`, `stoch`, ...) are bound by name.

---

# 6. THE MATCHING ENGINE (SERIES TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete` | `O(1)` | no match needed (constant: a degree-0 jet; discrete: not expanded) |
| 2 | **Series Tree PHF** on canonical key32 (container section 7), then canonical-hash verification (constants `a, b, c, k, n, alpha, s` bound as *parameters* of the leaf, not compared by value) | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (valuation, `g(0) = 0`, hypergeometric-term ratio, equality marker) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference or description-shaped name -> `lookup_name` (467 name-shaped rows) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, product, quotient, power, composition, reversion, `sum`/`prod` node, Fourier/orthogonal, operator series) | `O(1)` | `Structural` |
| 6 | `@ser_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (rational summand -> partial fractions; contour-summable -> residue sum; coefficient integral -> IST; transform-shaped -> transform engine; Pade -> functional-approx) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.15) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16031` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`x/(exp(x) - 1)`, `sin(x)/x`, `(-1)**n/(2*n + 1)`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and *non-regular* conditions specific to series (`g(0) = 0` for a composition, the ratio `t(n+1)/t(n)` being a *rational function of n* for class `H`, `f'(0) != 0` for reversion, the valuation of a quotient's denominator, `p = q + 1` for a `pFq`, an exponent being a non-negative integer) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the SST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "sum" | "prod" | "idx" | "cast:" type | "sel" | "alt" | "fact" | "poch" | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "V"        # an expansion variable
             | "N"        # a summation index (integer-valued, active)
             | "C"        # constant w.r.t. V and N (any)   | "C0" "C1" "C2" "Chalf" "Cm1"   # value-specialized constants
             | "L"        # affine in V: a*V + b with a a nonzero constant
             | "P"        # polynomial in V (degree >= 2)
             | "R"        # rational function of V
             | "A"        # analytic at the center (a jet exists; the node has a series)
             | "E"        # entire in V (jet with infinite radius)
             | "H"        # hypergeometric term in N: t(N+1)/t(N) a rational function of N
             | "G"        # geometric term c * q**N (H with constant ratio)
             | "Z"        # power-type term N**s (p-series class), s constant
             | "F"+id     # (fusion states below)   "Gm" = gamma/factorial of an affine index expression
             | "S"        # alternating sign alt(N) = (-1)**N
             | "Q"        # q-Pochhammer-type term (a; q)_N
             | "M"        # matrix / operator valued
             | "U"        # unclassified series sub-expression
             | "D"        # Discrete (index, predicate, integer outside a sum)
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fe1, Fsin, Fdq)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (n = Series Tree leaf)
```

The class lattice used by verify is `V < L < P < R < A`, `E` below `A` (entire is analytic), and for summands `G < H`, `Z < H`, `S` a sign multiplier compatible with every term class; `U` is above all (a `U` node can later be proved `A`/`H` and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `exp(x)` | `call:exp/1 V` -> **`K(e**x)`** (class `E`) |
| `x/(exp(x) - 1)` | `call:exp/1 V` -> `E`; `sub/2 E C1` -> `Fem1`; `div/2 V Fem1` -> **`K(x/(e**x - 1))`** (Bernoulli generating function, leaf 268, radius `2 pi`) |
| `sin(x)/x` | `call:sin/1 V` -> `Fsin`; `div/2 Fsin V` -> **`K(sinc)`** (leaf 247, entire) |
| `sin(x) * sin(x)` | `call:sin/1 V` -> `Fsin`; `mul/2 Fsin =` -> **`K(sin(x)**2)`** (leaf 249) |
| `1/(z*(z - 1))` | `sub/2 V C1` -> `L`; `mul/2 V L` -> `P`; `div/2 C1 P` -> `R` -> **Laurent annuli** (leaves 49-50, section 7.5) |
| `sum_(n>=1) 1/(n*(n+1)*(n+2))` | `add/2 N C1` -> `L`; `add/2 N C2` -> `L`; `mul/2 N L` -> `P`; `mul/2 P L` -> `P`; `div/2 C1 P` -> `H`; `sum/3 N C1 Cinf H` -> **`K(sum 1/(n(n+1)(n+2)))`** (leaf 135) |
| `sum_(n>=0) (-1)**n/(2*n + 1)` | `alt/1 N` -> `S`; `mul/2 C2 N` -> `L`; `add/2 L C1` -> `L`; `div/2 S L` -> `H` (alternating); `sum/3 N C0 Cinf H` -> Leibniz / `atan(1)` family |
| `sum_(n>=0) x**n/n!` | `pow/2 V N` -> `G`; `fact/1 N` -> `Gm`; `div/2 G Gm` -> `H`; `sum/3 N C0 Cinf H` -> **`K(e**x)`** |

## 6.4 Compiling the rule automaton (`SstRuleAutomaton`)

At build time the Series Tree catalog (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[VLP]`); `U` accepts any series class.
- **Pattern generation from catalog text**: catalog expressions use `x`, `z` for the variable and `n`, `k`, `m` for indices, `a, b, c, s, alpha, p, q, r` for constants (`(1 + x)**alpha`, `1 / (1 - x)**(k+1)`, `sum_(n>=1) 1/n**s`); the generator tokenizes the expression, maps constants to `C`, the variable to `V`, indices to `N`, and moves each region annotation (`|x| < 1`, `Re(s) > 1`, `-1 < x <= 1`, `(a != 0)`, `(g(0) = 0)`) into a **`DomainGuard`** attached to the leaf; the guard is not part of the regex.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `(1 + x)**alpha` with `C` exponent loses to `sqrt(1 + x)` (exponent `Chalf`), which loses to `1/(1 + x)` (`Cm1`), which loses to the equality fusion.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **composition validity** (`g(0) = 0`, valuation of `g` >= 1, asked of the jet of `g`), the **hypergeometric-term test** (ratio `t(n+1)/t(n)` reduced to a rational function in `n`: exact, over `Q(params)`), `f'(0) != 0` for reversion rows, `p = q + 1` / `p < q + 1` for `pFq` rows, integrality of exponents for polynomial truncation (`(1 + x)**alpha` with `alpha in N` terminates), and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 502 flat-matchable rows against `RegexLimits.max_set_patterns = 4096` -> `ceil(502 / 4096) = 1` shard, partitioned (if the limit is lowered) by head family; the hot set holds only the fusion-trigger transitions (target: tens to low hundreds of patterns). The 467 name/description-shaped rows have only a name pattern in the `name-*` shard; the 358 rules are dispatched structurally.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the Series Tree SHA-256 (`61c6b342...`, section 19).

### Built-in fusion families (each target is a catalog leaf or rule)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / rule (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Linear inner | `call:F(L)`, `pow(C, L)` | table leaf `F` with rescaled coefficients `a**n c_n`, radius `R/\|a\|` (e.g. `sin(k*x)`) | `a != 0` literal |
| Shift / re-centering | `call:F(add(V, C))` | re-expansion at the shifted center; radius `>= R - \|c\|`, exact by the nearest singularity (7.2) | `\|c\| < R` |
| Geometric | `div(C, sub(C, V))`, `div(C, add(C, V))` | rows 12-13 (`1/(1 -+ x)`), radius 1 | constant nonzero |
| Binomial | `pow(add(C, V), C)` , `call:sqrt(add(C, V))` | Newton binomial row 16 and its `1/sqrt`, `sqrt` rows | exponent constant; terminates if `alpha in N` |
| Exponential chain | `call:exp(G)` with `G` a jet of valuation >= 1 | composition rule 392/394 | `g(0) = 0` (else re-center first) |
| Bernoulli generating function | `div(V, sub(call:exp(V), C1))`, `div(mul(V, call:exp(V)), sub(call:exp(V), C1))` | rows 268-269, 429; radius `2 pi` | structural |
| Sinc / sine-over-variable | `div(call:sin(L), V)` | row 247 (entire) | argument is `V` or `k*V` |
| Square (equality) | `mul(U, =)` | `f(x)**2` leaf (e.g. `sin**2`, `asin**2`) instead of a generic Cauchy product | hash-cons equality |
| Reciprocal / quotient | `div(C, P)`, `div(U, U)` | rules 390-391: reciprocal recurrence; singularity analysis for the region | `a_0 != 0` after valuation shift |
| Logarithmic derivative | `div(call:D(G), G)` (derivative GST) | `ln` series by integration of a known series | derivative cofactor constant |
| Laurent annulus | `div(C, mul(V, sub(V, C)))`, rational with several poles | rows 49-50, rule 941 (annuli between pole moduli) | partial fractions (10.6) |
| `sum` of geometric / p-series | `sum(N, C, Cinf, G)`, `sum(N, C, Cinf, Z)` | rows of P04.C01 and P07.C01 (`zeta(s)`, geometric) | ratio / exponent literal |
| Telescoping | `sum(N, C, Cinf, H)` with rational `H` | rows of P07.C01/C03; ladder Y2 | partial-fraction telescoping certificate |
| Alternating | `div(S, L)`, `mul(S, Z)` | Leibniz-type rows (`atan`, `ln 2`, `pi/4`), test Z11 of ladder Z | monotone nonincreasing to 0 (proved, not sampled) |
| Hypergeometric term | `sum(N, C0, Cinf, H)` | pFq rows (P07.C04), rule 650; summation theorems | `p`, `q` read off the ratio |
| Lambert / divisor sums | `div(pow(V, N), sub(C1, pow(V, N)))` | P08 rows: `sum a_n x**n/(1 - x**n) = sum (sum_(d\|m) a_d) x**m` | `\|x\| < 1` |
| Dirichlet term | `pow(N, neg(C))` times arithmetic function | P10.C02 rows; abscissa rules | `Re(s)` guard |
| Fourier term | `mul(call:sin/cos(mul(N, V)), Z)` | P09.C01 rows: waves, Poisson kernel | period, even/odd symmetry |
| Matrix power series | `sum(N, C0, Cinf, mul(C, pow(M, N)))` | rules 1168-1174 (exp, Neumann, log) | `\|\|A\|\| < 1` or spectral radius (7.13) |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. The **jet propagation of Stage D** follows the same levels (a jet needs the jets of its children). Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The SST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|!!|@\*|@@|<-{1,3}|-{1,3}>|>=|<=|!=|[-+*/%@^<>=!&|(),\[\]:.;~_]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= sum_|prod_|oint_|integral|limsup|liminf|inf|O|series|summation|taylor|laurent
```

The catalog dialect is `sum_(n=0..inf) expr` and `sum_(n>=1) expr` (index bound forms `n>=a`, `n=a..b`, `n<=x`, `d|m` for divisor sums, `n squarefree` for restricted sums), `prod_(...)`, a trailing `, <region>` clause, `O(x**N)` remainders, `...` truncation markers (lexed, rejected as expression, accepted only in a *description* position), factorial `n!` and double factorial `n!!` (suffix operators), Pochhammer `(a)_n`, `_pF_q(...)`, and `C(n, k)`. The `..` operator is the bound separator and `inf` is lexed as a keyword only inside bounds. The Pratt parser yields a `sum`/`prod` request node; the region clause becomes a `SrsRegion` constraint on the request. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16036`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`SstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to Series Tree leaves, for leaves that cannot be recognized from shape alone (the 467 name-shaped rows):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `series`, `taylor`, `laurent`, `puiseux`, `asymptotic`, `summation`, `nsum`, `nprod`, `fourier_series`, `cheb_series`, `pade`, `$eval("sum_(...) ...")`, `$series` / `$sum` / `$prod` (**PENDING CONVENTION**) |
| Advanced math | `$std::advmath` series-approx, calculus-limits, special-function and number-theory libraries (zeta/eta/beta values, partitions, divisor sums) |
| Special functions | `$std::math`, `$std::numerics` special-function calls (`Gamma`, `zeta`, `Li_s`, `J_nu`, `Ai`, elliptic) -> their P05.C02 rows |
| Orthogonal families | `$std::math` Legendre/Chebyshev/Hermite/Laguerre/Jacobi/Gegenbauer constructors -> P09.C02 polynomial tables (`T_5(x) (Chebyshev, first kind)` etc.) |
| Hypergeometric / q | `hyp2f1`, `hypergeometric(p, q, a, b, z)`, `qpochhammer`, `qhyper` -> P07.C04, P08.C01 |
| Linear algebra | `$std::linalg` `expm`, `logm`, `sqrtm`, resolvent, Neumann solves -> P12.C01 |
| Summability / acceleration | `cesaro`, `abel_sum`, `borel_sum`, `aitken`, `wynn_epsilon`, `richardson`, `levin` -> P11.C02 |
| Layers / ML | Sentinel activation registry series rows (`GELU Series`, `Softmax Attention Taylor Linearization`) -> P13.C02 |

An expression intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `series-regex.csv`, `series-regex-sets.csv`, `series-id-map.md`. **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** `series.md` has no id column, so the SST allocates ids by the same word layout `word32 = bank << 16 | pid` with `bank = 0x0003` for the core catalog (the derivative engine owns `0x0000`; bank table in [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md) 3.2) and `pid = block << 8 | slot`, where **`block` = global chapter index** (the 23 chapters, in catalog order, take blocks `0x00..0x16`) and `slot` = position of the leaf in its chapter, appended **never reused**. The largest chapter (P04.C01, 134 leaves) fits in one 256-slot block, leaving blocks `0x17..0xFF` (233 blocks) for growth and new chapters. A regex hit carries the permanent id, resolved to the leaf through the Series Tree's `pid_to_leaf[]` table, then to the 8-byte hot leaf; ordinals change on rebuild, ids do not. **Key32 note** (*computed*): the FNV-1a keys reproduce the container's keys exactly (0 mismatches), 1305 distinct keys occur over the 1327 leaves; 21 keys occur more than once (43 leaves), resolved by branch scope exactly as the container prescribes.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7), name-shaped rows |

---

# 7. THE LADDERS: EXPANSION (X), SUMMATION (Y), CONVERGENCE TESTS (Z)

## 7.1 Order, rung contract and early exit

A request that is not satisfied by an exact table hit enters the ladder chosen by its kind: `Taylor`, `Laurent`, `Puiseux`, `AsymptoticPoint/Inf`, `Fourier`, `Orthogonal`, `Generating`, `Reversion`, `Multivariate`, `OperatorSeries` -> **ladder X**; `InfiniteSum`, `FiniteSum`, `PartialSums`, `Product`, `Summability`, `DirichletSeries`, `LambertSeries`, `Hypergeometric`, `QSeries` (as a *value* request) -> **ladder Y**; every infinite sum and every series whose region is not a catalog annotation first obtains its **convergence verdict** from **ladder Z** (7.9). Each rung takes a (sub-)request and returns one of: **Result** (certified), **Reduced** (a strictly simpler sub-request; recorded in the trail), **Handoff** (a typed task for a peer engine), **Inconclusive** (a labelled non-result, ladder Z only) or **Pass**. In the enum `SrsTechnique`, rung `Xk` is value `k - 1` and rung `Yk` is value `15 + k`.

| # | Ladder X rung | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| X1 | `Table` — PHF / regex flat match, shifts and rescalings (7.2) | expression head matches a `tay`/`laur`/`asym`/`orth` leaf | no |
| X2 | `Algebra` — jet sum, product, quotient, power, composition, exp/log with exact truncation tracking (7.3) | node is a combination of expandable operands | no |
| X3 | `TermByTerm` — expansion obtained from the derivative or the integral of a known series (7.12) | `f'` or `integral f` has a table jet and the guard holds | yes |
| X4 | `Holonomic` — coefficient recurrence from a linear ODE / recurrence with polynomial coefficients (sequences engine) | function defined by `P(x) f' = Q(x) f`-type relation, generating function of a recurrence | yes |
| X5 | `Singularity` — radius / annulus / region by singularity analysis (7.2, 10.4) | an expansion exists but its exact region is not annotated | no (always run to promote `exact`) |
| X6 | `Reversion` — Lagrange inversion, implicit functions (7.4) | inverse or implicit function of an expandable relation | yes |
| X7 | `LaurentPuiseux` — annuli, principal part, Newton polygon (7.5) | center is a pole, branch point or algebraic singular point | yes |
| X8 | `OrthExpansion` — Fourier and orthogonal coefficients (7.6) | request kind `Fourier` / `Orthogonal` | no |
| X9 | `Asymptotic` — Poincare series, Watson, Laplace, saddle, Stirling-type (7.7) | center at infinity / essential singularity / divergent series | yes |
| X10 | `NumericX` — certified numeric coefficients / enclosure (7.15) | all above `Pass`, or the cost model says cheaper | no (always last in the symbolic wish) |
| X11 | `OperatorSeries` — matrix / operator / Lie series (7.13) | operand is class `M` | yes |

| # | Ladder Y rung | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| Y1 | `TableY` — named sums and special values (catalog `named`, `conv`, `qser`, `dir` rows) | summand + bounds match a leaf | no |
| Y2 | `Telescoping` — geometric, arithmetico-geometric, rational summand via partial fractions (7.10) | class `G` / rational `H` | no |
| Y3 | `Gosper` — Gosper (indefinite) and Zeilberger + Petkovsek (definite) hypergeometric decisions (7.10) | class `H` | no |
| Y4 | `PowerTrick` — differentiate / integrate a known series, Abel limit (7.10, 7.12) | summand = coefficient of a table series times a polynomial in `n` | yes |
| Y5 | `ResidueSum` — `sum f(n) = -sum Res pi cot(pi z) f(z)` (7.10, 10.4) | rational / meromorphic `f` with the contour condition | yes |
| Y6 | `HypergeoThm` — Gauss, Kummer, Chu-Vandermonde, Saalschutz, Dixon, ... (7.8) | `pFq` at the special argument | yes |
| Y7 | `EulerMaclaurin` — Euler-Maclaurin, Abel-Plana with certified remainder (7.10) | smooth monotone summand | yes |
| Y8 | `TransformSum` — Poisson summation, Mellin, Z-transform hand-off (7.10, 10.8) | summand with fast-decaying transform | yes |
| Y9 | `Acceleration` — Aitken, Shanks/Wynn, Richardson, Euler, Levin, CVZ (7.11) | slowly convergent, verdict known | yes |
| Y10 | `Summability` — Cesaro, Abel, Borel, Euler, Riesz, Norlund; Tauberian upgrade (7.11) | request kind `Summability`, or verdict `Divergent` with a method requested | no |
| Y11 | `NumericY` — partial sums with certified tail (7.15) | all above `Pass`, or numeric-first rule of 9.2 | no |

For `SrsWish::Value` the cost model (9.2) may run Y11/X10 before the symbolic rungs when a certified number to the tolerance is cheaper. For `SrsWish::Symbolic` the ladder stops after the decided rungs with `closed_decided = 0` (Undecided) or `2` (proved no hypergeometric closed form) plus the best partial result (the recurrence, the leading terms), and never silently substitutes a number (`E16031` if nothing applies).

**Reduction measure and termination.** Every `Reduced` step must lower a well-founded measure `mu(request) = (expression_nodes, order_needed, tower_height)` lexicographically, or be a recognized fixed form (a reversion whose input is already a jet, a cyclic parts-like identity `S = A + c S` with `c != 1`). A rung that cannot show a decrease returns `Pass`. The global guard `ladder_budget` (target 128 rung applications per request) and `order_max` (target 256, the largest truncation order any plan may request) end every loop with `E16037`. Ladder Z runs **each test at most once per series** (13 tests), so it always terminates.

## 7.2 Table lookup, shifts, rescalings and region (rung X1, X5)

- **Table lookup** is the PHF hit of 6.1. The leaf's coefficient program is instantiated with the bound constants and its `DomainGuard` is evaluated: `(1 + x)**alpha` with a literal `alpha in N` terminates (polynomial, entire); `1/(1 - x)**(k+1)` needs `k` a non-negative integer; the region annotation of the row becomes the default `SrsRegion` (`exact = 1`).
- **Rescaling and substitution** (exact, no search): `f(a z)` has coefficients `a**n c_n` and radius `R/|a|`; `f(z**k)` has coefficients spread to multiples of `k` and radius `R**(1/k)`; `f(z) + g(z)`, `c f(z)` keep the catalog region (intersection); `f(1/z)` is the expansion of `f` at infinity.
- **Re-centering** `f(z + c)`: the coefficients are `f^(n)(c)/n!` (derivative-GST hand-off or the jet of the closed form composed with the shift); the region is the disc about `c` of radius `R - |c|` as a **guaranteed** bound and the true radius is the distance from `c` to the nearest singularity (below).
- **Singularity analysis (rung X5, region stage C)**: the radius of an expansion about `c` is the distance to the nearest singularity of the analytic continuation (catalog rule 404, Cauchy-Taylor; composite rule 403). For rational and meromorphic expressions the poles come from the **solve engine** (zeros of the denominator, `exp(z) = 1 -> z = 2 pi i k`), for elementary expressions from the branch points of `ln`, `sqrt`, `asin`, `atan` and the zeros of their arguments. The planner returns the exact radius together with the **limiting singularity node** (`SrsRegion.singular_nodes`) and sets `exact = 1` only when the singularity found is a *true* singularity of the function (a pole, a branch point of the principal branch, an essential point), not a removable one (a pole whose residue and principal part vanish is discarded: `sin(z)/z` has no singularity at 0). A candidate from the Cauchy-Hadamard limit `1/R = limsup |a_n|**(1/n)` (limits engine) is accepted only if the limit is *proved*; a numeric ratio of coefficients is a cross-check, never a radius (example 17.2: the numeric estimate at `2n = 12` is `5.93` while the true radius is `2 pi = 6.2832`).
- **Boundary behaviour** is part of the region: `SrsRegion.boundary_status` records, for the points on `|z - c| = R`, divergence, conditional or absolute convergence. Catalog rows state it (`-1 < x <= 1`, `|x| <= 1`); for a new series the planner applies Abel's limit theorem (leaf 3) and the Z ladder to the coefficient sequence at the boundary points (a pole on the circle forces divergence there; `ln(1 + x)` at `x = 1` is conditional by Leibniz, at `x = -1` divergent by the harmonic series).

## 7.3 Series algebra and exact truncation-order tracking (rung X2)

Every region node carries a **jet** `SrsSeries`: valuation `v`, ramification `e`, truncation order `m` (exact through exponent `m - 1`), coefficient program, status, region. Bottom-up propagation is **Taylor-mode AD** (catalog rule 1278) with the closed recurrences of the algebra chapter: product = Cauchy product (rule 389), reciprocal and quotient (390-391), power by the J. C. P. Miller recurrence (393), exponential and logarithm (394-395), composition (392), Newton iteration for the inverse (400). **Order rules** (exact, `m_X`, `v_X` the order and valuation of `X`; valuations may be negative, exponents are in units of `1/e`):

| Operation | Valuation | Truncation order | Region | Status |
| :--- | :--- | :--- | :--- | :--- |
| `A +- B` | `min(vA, vB)`, **recomputed from the stored coefficients** after cancellation | `min(mA, mB)` | `RA` intersect `RB` | worst of the two (`Convergent` < `Asymptotic` < `Summable` < `Formal`) |
| `A * B` | `vA + vB` | `min(mA + vB, mB + vA)` | intersect | worst |
| `1 / A` (`a_vA != 0`) | `-vA` | `mA - 2 vA` (relative precision `mA - vA` preserved) | `RA` minus the nearest zero of `A` (X5) | `Convergent` only if `A` is |
| `A / B` | `vA - vB` | `min(mA - vB, mB + vA - 2 vB)` | intersect, minus zeros of `B` | worst |
| `A ** s` (`s` rational, `a_vA != 0`) | `s vA` (must lie in `(1/e) Z`; else ramification grows) | `m_A` shifted: relative precision preserved | `RA` minus branch points (zeros of `A`) | worst |
| `f(g)`, `g(0) = 0`, `vg >= 1`, `j` = lowest positive exponent of `f` with `f_j != 0` | `vf * vg` | `min(mf * vg, mg + (j - 1) * vg)` | `{ z in Rg : g(z) in Rf }` (lower bound by the majorant series `sum \|g_n\| r**n < Rf`, exact by X5) | worst |
| `dA/dz` | `vA - 1` (if `vA != 0`) | `mA - 1` | same radius (rule 1) | same |
| `integral A dz` | `vA + 1` (a non-zero `z**(-1)` coefficient produces `ln z`: the result leaves the Laurent class, flag `Log`) | `mA + 1` (constant of integration stated separately) | same radius (rule 2) | same |
| `A(z**k)` | `k vA` | `k mA` | radius `R**(1/k)` | same |
| reversion `g = f**(-1)`, `vf = 1` | `1` | `mf` (coefficient `n` of `g` needs coefficients up to `n` of `f`: Lagrange, 7.4) | 7.4 | same |
| `A(z) B(z)` Hadamard product (rule 402) | — | `min(mA, mB)` | `RA * RB` | same |

**Relative precision** `rho = m - v` (the number of known coefficient slots) is the quantity that survives products and quotients (`rho = min(rhoA, rhoB)`); additive cancellation can *lose* slots (`v` rises), which is detected from the stored coefficients and recorded as `lost_slots`. When a result needs more slots than remain (the leading term cancelled and the first nonzero coefficient is not yet known) the planner **re-expands the operands to a larger order** (`order_step`, target 2) up to `order_max` and otherwise returns the jet marked `NeedMore`; this loop is exactly what the LST drives through its `order_lo..order_hi` request (10.3).

*Checked examples* (exact rationals, pure Python; section 17). **Product with equal factors**: `sin x` to `O(x**9)` (valuation 1, order 9) times `sin 2x` to `O(x**9)` gives valuation 2 and order `min(9 + 1, 9 + 1) = 10`: the coefficients through `x**9` agree with `(cos x - cos 3x)/2`, and the coefficient of `x**10` of the truncated product, `127/18900`, differs from the true `7381/907200`, so the stated order is sharp. **Composition**: `exp(sin x)` with `f = exp` truncated at order 9 and `g = sin x` (valuation 1, order 9, `j = 1`): order `min(9 * 1, 9 + 0 * 1) = 9`, coefficients `1, 1, 1/2, 0, -1/8, -1/15, -1/240, 1/90, 31/5760` through `x**8`.

**Costs** (design): sum `O(N)`; product `O(N**2)` (Karatsuba/FFT above `fft_threshold`, target 64); reciprocal, power, exp, log by recurrence `O(N**2)`; composition by the Brent-Kung scheme `O(N**(5/2))` (or Horner `O(N**3)`); reversion by Lagrange `O(N**3)` or Newton `O(N**2 log N)`. One jet of order `N` answers every request of order `<= N` on the same expression (9.1).

## 7.4 Reversion and implicit functions (rung X6)

For `y = f(x)`, `f(0) = 0`, `f'(0) != 0` the inverse has `[y**n] f**(-1)(y) = (1/n) [x**(n-1)] (x/f(x))**n` (Lagrange inversion, rules 6, 396; Lagrange-Burmann 397, implicit form 398, Lagrange-Good for several variables 399, series of an implicit function 401). Preconditions are checked, not assumed: `f'(0) != 0` (else the Newton polygon route of 7.5), `vf = 1` after normalization. The result keeps the order `m` of `f`. **Region of the inverse**: the inverse is analytic up to the nearest **critical value** `f(w)` with `f'(w) = 0` reached by analytic continuation of the principal branch (solve engine for `f'(w) = 0`), or the boundary of the image of `f`'s disc; the planner confirms that the candidate is reached along the ray (a numeric continuation of the branch by Newton steps) before setting `exact = 1`, otherwise it reports a lower bound. Catalog check: `y = x e**x` has `f'(-1) = 0` and critical value `f(-1) = -1/e`, matching the row `W_0(x)` with radius `1/e`.

## 7.5 Laurent, Puiseux and annuli (rung X7)

- **Annuli.** For a function with singularities at moduli `|a_1| < |a_2| < ... < |a_k|` about center `c`, the Laurent expansions live on the open annuli `0 < |z - c| < |a_1|`, `|a_i| < |z - c| < |a_(i+1)|`, `|z - c| > |a_k|`, and **each annulus has its own expansion** (catalog rule 941, rows 49-50). The planner returns the expansion for the annulus containing the requested point (or every annulus when asked), each with `kind = Annulus`, `r_in`, `r_out`, and never an expansion valid "everywhere". Rational functions: partial fractions (10.6) then the geometric expansion of each simple fraction in the direction fixed by the annulus (`1/(z - a) = -sum (z/a)**n / a` for `|z| < |a|`, `= sum a**n / z**(n+1)` for `|z| > |a|`). Meromorphic functions: principal parts and `c_n = (1/2 pi i) oint f(w)/(w - c)**(n+1) dw` via the residue engine (10.4); an **infinite principal part** is an essential singularity (`e**(1/z)`, row 48) and the plan carries `HasBranch`-like flag `Essential` with `status = Convergent` on the punctured plane.
- **Valuation and order.** A pole of order `p` gives `v = -p`; the order rules of 7.3 hold unchanged with negative valuations; the principal part is **always exact** when the singular part is rational, the regular part carries the truncation.
- **Puiseux.** At an algebraic singular point the **Newton polygon method** (rules 949-951) gives branches `sum c_k z**(k/e)` with ramification `e` (`SrsSeries.ramification`); orders are counted in units of `1/e` and a branch is reported with its monodromy class; a branch that is not single-valued on the requested neighbourhood is returned per branch, never merged. Generalized (Hahn) series (rule 952) are formal only.
- *Checked*: `1/(z(z - 1))` on `0 < |z| < 1` is `-sum_(n=-1..inf) z**n`: at `z = 0.5` the function is `-4` and the series gives `-4` (`-(2 + 1 + 0.5 + ...)`); on `|z| > 1` it is `sum_(n>=2) z**(-n)`: at `z = 2` both give `0.5`.

## 7.6 Fourier and orthogonal expansions (rung X8)

- **Coefficients** `c_n = (1/T) integral(0..T) f(t) e**(-i n w t) dt` (rule 774; period `2L` 776; half-range 777; symmetry shortcuts 778) are **integral requests to the IST** ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md)): closed forms for waves and kernels from the `four` rows, otherwise certified quadrature (functional-approximation tree) with the error target set by the requested truncation. Even/odd symmetry (hash-cons test `f(-x)`) halves the work and removes the other family; periodic extension is made explicit.
- **Convergence class is part of the result** (a function series has *no radius*; its region is an interval and a *mode*): `Pointwise(f(x+) + f(x-))/2` for piecewise `C**1` (Dirichlet's theorem, rule 779; uniformly on closed intervals of continuity); Dini (780) and Jordan (781) tests for local conditions; `L**2` convergence for every `f in L**2` (Riesz-Fischer, 790) with Parseval (791) and Bessel (793); almost-everywhere convergence for `L**p`, `p > 1` (Carleson-Hunt, 788); **no pointwise claim for a merely `L**1` function** (Kolmogorov's counterexample, 789); Fejer means converge for every continuous `f` (783, Cesaro-type: status `Summable`). The decay of coefficients bounds smoothness (795, Riemann-Lebesgue 794); termwise differentiation of the series requires the guards of 7.12.
- **Gibbs flag.** At a jump of size `J` the partial sums overshoot by about `0.0895 J` and the plan carries `Gibbs` (flag) rather than claiming uniform convergence across the jump. *Checked*: the square wave `(4/pi) sum sin((2k+1)x)/(2k+1)`, `J = 2`, has its maximum partial sum at `x = pi/(2K)`: `1.178981827` for `K = 200` (overshoot `0.0894909 J`), `1.178979875` for `K = 800`, tending to `1.17898`.
- **Orthogonal polynomials** (P09.C02): weight, interval and norm come from the row (`Legendre Orthogonality`, `Chebyshev Orthogonality`, ...); coefficients `<f, phi_n>_w / ||phi_n||_w**2` by IST with the weight; convergence in the weighted `L**2` (completeness, rule 848); Sturm-Liouville expansion theorem (841) for eigenfunction series. **Chebyshev series of an analytic function** (rule 849): convergence is geometric with the **Bernstein ellipse parameter** `rho = |z* + sqrt(z*^2 - 1)|` (`> 1`, from the nearest singularity `z*` of `f` found by X5) and, for any `rho' < rho` and `M = max |f|` on the ellipse `E_rho'`, the coefficient bound `|a_k| <= 2 M rho'**(-k)` and hence the **rigorous tail** `sum_(k>n) |a_k| <= 2 M rho'**(-n)/(rho' - 1)`; coefficients are computed by the cosine transform (rule 850) with aliasing checked by doubling the node count. *Checked*: for `f = 1/(2 - x)` (pole `z* = 2`, `rho = 2 + sqrt 3 = 3.7321`) the exact coefficients `a_k = 2 rho**(-k)/sqrt 3` agree with a numeric cosine transform (`a_5 = 0.00159489329`, `a_10 = 2.2029e-6`).

## 7.7 Asymptotic expansions (rung X9)

- **Definition and region.** `f(x) ~ sum a_n (x - x0)**(-n)` in the sense of Poincare (rule 1060) holds on a **sector** `SrsRegion.kind = Sector` with `status = Asymptotic`; the series is typically divergent. **Algebra of asymptotic series** (validity table): sum and product (Cauchy product) are valid on the common sector; division valid when the leading coefficient is nonzero; **termwise integration is valid**; **termwise differentiation is not valid in general** and is licensed only if `f'` is known to possess an asymptotic expansion (analyticity in the sector, or a Watson-type representation): otherwise the plan refuses (`E16035`); composition `F(f(x))` requires `f -> infinity` or `F` analytic at the limit.
- **Methods** (hand-offs to the integral and limits engines; the catalog rules provide the statements): Watson's lemma (1064) for `integral e**(-xt) f(t) dt`; Laplace's method (1065) with Stirling's formula as its worked case (1066); stationary phase (1067); steepest descent (1068); endpoint expansions by repeated integration by parts (1076); Euler-Maclaurin as an asymptotic series (1077) and its remainder (1080); Abel-Plana (1078).
- **Optimal truncation (superasymptotics, rule 1062).** For terms `a_n ~ n!/A**n x**(-n)` the smallest term is at `n ~ A x`; the plan truncates just before it and reports the remainder. The **remainder bound** kind is `FirstOmitted` and is `rigorous = 1` only for the classes where the sign pattern is *proved*: Stieltjes-type series (rule 1075; the error has the sign of the first omitted term and magnitude at most that term for real `x > 0`, as for `E_1`), Watson-type integrals with a proved majorant; otherwise the estimate is the Gevrey-1 order `~ sqrt(2 pi A x) e**(-A x)` marked `rigorous = 0`.
- **Stokes phenomenon flag.** The sector of validity ends at **Stokes rays** (`SrsRegion.stokes_rays`: where the subdominant exponential changes coefficient; rules 1069-1070, Airy `Ai`); an evaluation request outside the sector, or on a Stokes ray without a smoothing prescription, raises `E16034`; the planner never extends a sector silently and never differentiates the Stokes multiplier away.
- **Borel summation** (rules 1071-1073, 1063): the formal series is tested for **Gevrey-1** growth `|a_n| <= C A**n n!`; if so the Borel transform `B(t) = sum a_n t**n/n!` has radius `1/A`; the plan continues `B` along the requested ray (limits/residue hand-offs for singularities) and integrates `integral(0..inf) e**(-t) B(x t) dt`; singularities of `B` **on the ray** are Stokes lines (result flagged, no value). Padé-Borel and Padé summation (rule 1074) go to the functional-approximation tree with rigorous bracketing only for Stieltjes series (7.11).
- *Checked*: `E_1(10) = 4.15696892968e-6` (series, 60 digits); the asymptotic series `(e**(-10)/10) sum (-1)**n n!/10**n`, smallest term at `n = 9, 10` (`3.6288e-4`); truncating after `n = 9` gives error `-8.04e-10` against the first-omitted-term bound `1.647e-9`; truncating one term earlier or later increases the error (`+8.4e-10` after `n = 8` or `n = 10`, `+3.5e-9` after `n = 4`, `5.9e-9` after `n = 16`, `7.4e-8` after `n = 20`).

## 7.8 Dirichlet, Lambert, hypergeometric and q-series

| Family | Region and decision | Rules / rows |
| :--- | :--- | :--- |
| Dirichlet series `sum a_n n**(-s)` | half-plane `Re s > sigma_c` (conditional), `Re s > sigma_a` (absolute), `0 <= sigma_a - sigma_c <= 1`; `sigma_c = limsup ln\|A_N\|/ln N` (limits engine, rule 1003); products = Dirichlet convolution (1005); **Euler products** `prod_p 1/(1 - a_p p**(-s))` valid in the absolute half-plane (1006-1007); summatory asymptotics by Perron / Mellin (1008, 1011, Mellin engine); continuation beyond `sigma_c` only through catalog functional equations (1016, row names) and flagged `Continued`, never by the series itself | P10.C02 |
| Lambert / divisor sums | `\|q\| < 1`; `sum a_n x**n/(1 - x**n) = sum_m (sum_(d\|m) a_d) x**m`; coefficient extraction by divisor sums | P08.C01 |
| q-series, partitions, theta, Eisenstein | `\|q\| < 1` (upper half-plane `Im tau > 0`); **identity checks** by coefficient comparison to the Sturm bound: two level-1 modular forms of weight `k` are equal iff their first `floor(k/12) + 1` coefficients agree. *Checked*: `E_4**2 = E_8` (`1 + 480 q + 61920 q**2 + 1050240 q**3 + ...`, first 12 coefficients equal) | P08.C01, rows with `E_k`, `theta` |
| `pFq` (rule 650) | `p < q + 1`: entire; `p = q + 1`: radius 1, **boundary** `z = 1` converges absolutely iff `Re(sum b - sum a) > 0`, `z = -1` conditionally iff `> -1` (rule 651); `p > q + 1`: **formal / asymptotic only** (divergent) unless terminating (an upper parameter in `-N`, rule 652: polynomial, entire); argument moved into the region by Pfaff / Euler / Kummer transformations (658-660), flagged `Continued`; q-analogues by the ratio test in `q` | P07.C04 |
| Hypergeometric summation theorems (Y6) | pattern -> value with guards: Gauss `2F1(a, b; c; 1) = Gamma(c) Gamma(c-a-b)/(Gamma(c-a) Gamma(c-b))` for `Re(c - a - b) > 0`; Kummer, Chu-Vandermonde, Pfaff-Saalschutz, Dixon rows. *Checked*: `2F1(1, 1; 3; 1) = Gamma(3) Gamma(1)/(Gamma(2) Gamma(2)) = 2`, and the term is `n!/(3)_n = 2/((n+1)(n+2))` which telescopes to `2` (partial sum to `10**5`: `1.99998`, tail `2/(N+1) = 2e-5`) | P07.C04 |

## 7.9 The convergence-test ladder (ladder Z)

Applied to an infinite series `sum a_n` (and, for a series in `z`, to its coefficient sequence on the boundary of the region and to the terms at a given `z`). Tests are tried in the order below, **each at most once**; each returns `Converges` (absolutely or conditionally, with the tail bound it supports), `Diverges`, or **`Inconclusive(test, limit value)`**, which is recorded in the trail and *never retried*. The ladder stops at the first decisive answer.

| # | Test (`SrsConvTest`, catalog leaf) | Decision data | Returns | Tail bound produced |
| :-: | :--- | :--- | :--- | :--- |
| Z1 | n-th term (divergence test, leaf 76) | `lim a_n` (limits engine) | `a_n -/-> 0` => `Diverges`; `a_n -> 0` => `Inconclusive` (necessary only) | — |
| Z2 | Table series: geometric (78), `p`-series (85), **Bertrand** `sum 1/(n**p (ln n)**q)` (rule 86) and the extended iterated-log form; the 82 `conv` rows | asymptotic leading term `a_n ~ c n**(-p) (ln n)**(-q)` (limits engine, hand-off 10.3) | decided completely: converges iff `p > 1`, or `p = 1` and `q > 1` | integral-test tail |
| Z3 | Comparison (79) and **limit comparison** (80) against a Z2 benchmark | `a_n, b_n > 0` eventually (sign **proved**), `lim a_n/b_n` finite nonzero (or `0`/`inf` one-sided) | decided with the benchmark | majorant's tail |
| Z4 | Ratio (d'Alembert, leaf 81) | `L = lim \|a_(n+1)/a_n\|` | `L < 1` abs. converges, `L > 1` (or `inf`) diverges, `L = 1` `Inconclusive` | geometric tail `a_N q/(1 - q)` when `\|a_(n+1)/a_n\| <= q < 1` for `n >= N0` **proved** |
| Z5 | Root (Cauchy, leaf 82) | `L = limsup \|a_n\|**(1/n)` | as Z4; strictly stronger than Z4 | geometric tail |
| Z6 | Integral (Maclaurin-Cauchy, leaf 83) | `f >= 0` decreasing on `[N0, inf)` **proved**, `a_n = f(n)`, integral engine for `integral f` | converges iff the integral converges | `integral(N+1..inf) f <= R_N <= integral(N..inf) f` (two-sided, rigorous) |
| Z7 | Raabe (leaf 87) | `a_n > 0`, `R = lim n (a_n/a_(n+1) - 1)` | `R > 1` converges, `R < 1` diverges, `R = 1` `Inconclusive` | — |
| Z8 | Bertrand's ratio test (leaf 88) | `B = lim ln n (n (a_n/a_(n+1) - 1) - 1)` | `B > 1` converges, `B < 1` diverges, `B = 1` `Inconclusive` | — |
| Z9 | Gauss (leaf 89) | `a_n/a_(n+1) = 1 + h/n + c_n/n**r`, `r > 1`, `c_n` bounded | converges iff `h > 1` (decides the hypergeometric boundary cases) | — |
| Z10 | Kummer (leaf 90) / Cauchy condensation (84) / Schlomilch (118) / Ermakoff (122) / logarithmic test (121) | auxiliary `p_n > 0` with `sum 1/p_n` divergent; or `a_n` nonincreasing | generalizes Z4/Z7/Z9; condensation reduces to `sum 2**k a_(2**k)` | condensed tail |
| Z11 | Alternating (Leibniz, leaf 92) | `\|a_n\|` nonincreasing to `0` **proved** | `Conditional` (or `Absolute` if `sum \|a_n\|` converged earlier) | `\|R_N\| <= \|a_(N+1)\|`, sign of the first omitted term |
| Z12 | Dirichlet (93) / Abel (94) tests, summation by parts (95) | partial sums of one factor bounded, the other monotone to `0` (Dirichlet) / bounded monotone (Abel) | `Conditional` | `\|R_N\| <= 2 \sup\|A\| \, b_(N+1)` |
| Z13 | Numeric evidence | partial sums | **never decides**; produces an enclosure only if a tail bound from Z2-Z12 exists, else a flagged estimate | — |

**Absolute before conditional.** The absolute tests (Z2-Z10) run on `|a_n|` first; only if `sum |a_n|` is `Divergent` or `Inconclusive` are the conditional tests Z11-Z12 tried. **Inconclusive handling**: a test that returns `L = 1` (ratio, root, Raabe, Bertrand ratio) records the limit and the *next stronger test in the chain* (Z4 -> Z7 -> Z8 -> Z9 / Z10) is tried; if the ladder ends `Inconclusive`, the verdict is `ConvKind::Inconclusive` (symbolic wish: `E16035` in strict mode, otherwise the labelled non-result), the series is **not** treated as divergent, and the numeric rung may produce a flagged estimate but never a convergence claim. **Uniform convergence tests** (Weierstrass M-test 98, Dirichlet/Abel for functions 99, Cauchy criterion 123, Dini's theorem 124) license term-by-term operations (7.12). **Rearrangement and products**: a series proved only *conditionally* convergent is never reordered, split by linearity, or multiplied (Riemann's rearrangement theorem 102; Mertens' theorem 105 needs one absolutely convergent factor; the catalog's Cauchy-product counterexample 108 is a regression test).

*Checked consistency* (section 17): `a_n = 1/(n (ln n)**2)`, `n >= 2`: Z1 inconclusive (`a_n -> 0`), **Z2 decides** (Bertrand, `p = 1`, `q = 2 > 1`: converges, absolutely, positive terms), tail by Z6. As a **test-suite invariant** (`--verify-tests`) the tests that cannot decide are run too and must never contradict: ratio `0.99987830` at `n = 10**4` (`0.99999886` at `10**6`, limit `1`: inconclusive), root `0.99863583` (limit `1`: inconclusive), Raabe `1.21716` at `10**4` and `1.14476` at `10**6` (limit exactly `1`, approaching from above like `1 + 2/ln n`: inconclusive, and a sample above `1` **cannot** be read as `R > 1`), Bertrand ratio `2.000111` at `10**4`, `2.0000011` at `10**6` (`B = 2 > 1`: converges, consistent with Z2).

## 7.10 Closed-form summation: telescoping, Gosper, Zeilberger, residue sums, Euler-Maclaurin

**The decision boundary, stated precisely** (analogue of the Risch table of the IST). Decided classes:

| # | Class | Procedure | Decision |
| :-: | :--- | :--- | :--- |
| S1 | Geometric and arithmetico-geometric `sum p(k) q**k`, `p` polynomial | closed form by differentiating the geometric series (`sum k q**k = q/(1-q)**2`) or by Y4 (power-series trick with Abel limit at `\|q\| = 1`); finite sums by the formula | always closed form, region `\|q\| < 1` for infinite sums |
| S2 | Rational summand `R(n)` over `Q(params)`, summed over an integer range | partial fractions (10.6); a finite sum telescopes exactly when the decomposition pairs `A/(n+a)` with `-A/(n+a+1)`-shifts; an infinite sum of `sum_i A_i/(n + a_i)` converges iff `sum A_i = 0` and equals `-sum A_i psi(1 + a_i)` (digamma; rational when the `a_i` are integers) | **complete**: closed form in rationals/digamma, or proved divergent |
| S3 | **Indefinite hypergeometric summation (Gosper)**: `t_k` with `t_(k+1)/t_k` a rational function of `k` over `Q(params)` | **Gosper's algorithm decides** whether there exists a hypergeometric `T_k` with `T_(k+1) - T_k = t_k`; if yes it returns `T_k = R(k) t_k` with `R` rational, else it proves that **no hypergeometric antidifference exists** (it requires finding non-negative integer roots of a resultant: finite and exact) | decided; certificate verified by exact rational-function identity (stamp `Certificate`). A "no" means *no hypergeometric antidifference*, **not** "no closed form": `sum 1/k` (partial sums `H_n`) is not Gosper-summable and `H_n` is a different closed object |
| S4 | **Definite proper-hypergeometric sum `sum_k F(n, k)` (Zeilberger)** | creative telescoping returns a recurrence `sum_i c_i(n) s(n + i) = 0` of order `<= d` with a rational certificate (**terminates for every proper hypergeometric `F`**, Wilf-Zeilberger); **Petkovsek's `Hyper`** then decides whether the recurrence has a hypergeometric solution | three outcomes: **closed form** (hypergeometric solution + initial values), **`RecurrenceOnly`** (verified recurrence and initial values: `s(n)` is P-recursive, reported as such, not as a closed form), or `Undecided` outside the class (not proper hypergeometric: harmonic numbers, Bernoulli numbers, `ln` in the term). q-analogues (q-Gosper, q-Zeilberger) are the same decisions over `Q(params)(q**k)` |
| S5 | Catalog hypergeometric theorems (7.8, rung Y6) and Faulhaber (rule 597, rows P07.C03) | pattern -> value, guards checked | decided on the catalog |
| S6 | **Residue sums**: `sum_(n in Z) f(n) = -sum_(poles of f) Res(pi cot(pi z) f(z))` (alternating: `pi/sin(pi z)`) | valid when `f` is meromorphic with no poles at integers (else modified principal parts) and `z f(z) -> 0` uniformly on the squares through `N + 1/2` (e.g. `f = O(\|z\|**(-2))`); the **contour condition is the guard**, poles/residues from the residue engine (hand-off 10.4) | closed form in elementary/hyperbolic functions when the poles are known |
| S7 | Euler-Maclaurin / Abel-Plana (rules 11, 1077, 1078, 1080) | `sum_(k=a+1..b) f(k) = integral(a..b) f + sum_(k=1..p) (B_k/k!)(f^(k-1)(b) - f^(k-1)(a)) + R_p`; certified remainder: if `f^(2p)` and `f^(2p+2)` keep a constant sign on `[a, b]`, **`\|R_p\| <= \|first omitted term\|`** (sign of the omitted term); in general `\|R_p\| <= (2 zeta(2p)/(2 pi)**(2p)) integral \|f^(2p)\|` | asymptotic evaluation with a rigorous bound; **not** a closed form |
| S8 | Poisson summation (rules 802-803) | `sum f(n) = sum f^(k)`, `f` Schwartz or with `O(1/(1+\|x\|**(1+eps)))` decay of `f` and `f^` (Fourier engine hand-off) | decided when the transform is in the Fourier table |

**Not decided** (returns `closed_decided = 0`, hands the summand to Y9-Y11 and **never** claims "no closed form"): summands outside S1-S8 (nested harmonic numbers `sum H_n/n**2` appear only as catalog *rows*, P07.C01 Euler sums, matched by name); non-proper hypergeometric terms; terms with `ln n`, `floor(n)`, arithmetic functions (`mu`, `sigma`) outside the Dirichlet rows; recurrences of order above `order_max`. `Undecided` + `Symbolic` wish -> `E16031`; `Undecided` + `Value`/`Both` -> the numeric ladder.

*Checked*: **Gosper**: `t_k = k k!`, certificate `T_k = k!` (`R(k) = 1/k`), `T_(k+1) - T_k = (k+1)! - k! = k k!` exactly for `k = 1..29`, so `sum_(k=1..n) k k! = (n+1)! - 1` (`n = 10`: `39916799`). **Not Gosper-summable**: `t_k = 1/k` (ratio `k/(k+1)`); the partial sums `H_n` have ratios `3/2, 11/9, 25/22, 137/125, ...` that are not a rational function of `n`. **S2**: `sum_(n>=1) 1/(n(n+1)(n+2)) = 1/4` (leaf 135; exact partial sum `1/4 - 1/(2(N+1)(N+2))`, at `N = 1000` `0.2499995015`). **S6**: `sum_(n>=1) 1/(n**2 + 1) = (pi coth pi - 1)/2 = 1.0766740475` (leaf 177; direct sum to `2*10**6` plus tail `1.0766740475`); the residues of `pi cot(pi z)/(z**2 + 1)` at `z = +-i` each equal `-pi coth(pi)/2`, so `sum_(n in Z) = pi coth pi = 3.1533480949`. **S7**: `zeta(2)` with `N = 10`: `sum_(k=1..9) 1/k**2 + 1/N + 1/(2N**2) + 1/(6N**3) - 1/(30N**5) + 1/(42N**7) = 1.64493406688`, error `+3.26e-11`; the first omitted term (`B_8`) is `-3.33e-11`, bounding the error as required (derivatives of `x**(-2)` alternate and are monotone).

## 7.11 Acceleration and summability (rungs Y9, Y10)

| Method (catalog leaf) | Applies when | Exact / valid for | Rigorous? |
| :--- | :--- | :--- | :--- |
| Aitken `Delta**2` (1135) | linearly convergent sequence `s_n -> S` | exact for `s_n = S + c q**n`, `\|q\| < 1` | a posteriori only (error estimate `\|s'_n - s_(n+2)\|`) |
| Shanks / Wynn epsilon (1136) via **Pade** (functional-approx tree) | sums of a few exponentials, meromorphic limits (Montessus de Montfort), Stieltjes | exact for sequences that are sums of `k` exponentials; `eps_(2k)` = Pade `[n+k/k]` | **only for Stieltjes series**: paired approximants `[N-1/N]`, `[N/N]` bracket the Stieltjes function (rule 1075); else heuristic |
| Richardson (1137) | known asymptotic scale `s_n = S + c_1 n**(-p) + ...` | eliminates leading terms of the scale | needs the scale proved (else flagged) |
| Euler transform (rules 10, 1119; row 1167) | alternating series with monotone terms | `sum (-1)**n a_n = sum_k (-1)**k (Delta**k a_0)/2**(k+1)` | the transformed tail inherits the alternating bound |
| Levin (1112), **Cohen-Villegas-Zagier** (1111) | alternating series whose terms are moments of a positive measure on `[0, 1]` | CVZ error `~ (3 + sqrt 8)**(-n)` | yes for the CVZ class (moment condition **proved**) |
| Euler-Maclaurin tail (1138), Kummer's transformation (1139) | smooth monotone terms / series with a comparison series of known sum | subtracts a summable comparison series | tail bound from S7 |

**Acceleration is for convergent sequences only.** Applying it to a divergent sequence returns the *antilimit*, which is a **summability value**, not a sum: Aitken on the partial sums `s_n = 2**(n+1) - 1` of `1 + 2 + 4 + ...` gives exactly `-1` (checked), the Abel/Euler/Borel value of row 1141's geometric neighbours. The planner therefore requires the verdict `Convergent` from ladder Z before using Y9 as a *sum*; if the verdict is `Divergent` or `Inconclusive` the output is `Summable(Aitken)`, flagged, and `ConvKind` stays as it was.

**Summability (Y10).** Cesaro `(C,1)` (rules 7, 1114), `(C,k)` (1115), Holder (1116), Abel (8, 1117), Borel (9, 1118), Euler `(E,q)` (1109, 1119), Riesz means (1120), Norlund (1121), Mittag-Leffler star (1122), zeta regularization (1124): each is a **regular** method (rule 1113: it assigns the ordinary sum whenever the series converges). Consistency rules from the catalog (Frobenius, rule 1132: `(C,1)` implies Abel with the same value) are used to cross-check two methods. The output is **`Summable(method, value)`**, **never** `Convergent`. The only bridge back is a **Tauberian condition** checked on the coefficients: Tauber `a_n = o(1/n)`, Hardy `a_n = O(1/n)` (rule 1127), Littlewood (1128), Karamata (1129-1130, `a_n >= 0`), Wiener-Ikehara (1020): if `n a_n` is bounded (limits engine) and the series is Abel summable, then it **converges** to the same value, and only then does the verdict become `Convergent` with a stamp naming the theorem.

*Checked*: Grandi `1 - 1 + 1 - 1 + ...` (row 1141): Cesaro mean of the first `1000` partial sums `= 0.5`; Abel at `r = 0.999`: `0.50025012`, equal to `1/(1 + r)`; `n a_n = n (-1)**n` is unbounded, so no Tauberian upgrade (consistent: the series diverges). **Aitken on convergent Leibniz** (`pi/4`, rule 1322): `S_8 = 0.813091`, `S_9 = 0.760460`, `S_10 = 0.808079`; accelerated `0.785460` (error `6.2e-5`, against `2.3e-2` for `S_10`); **Euler transform** of `ln 2 = sum (-1)**n/(n+1)`: `20` terms of `sum 1/((k+1) 2**(k+1))` give `0.693147137` (error `4.3e-8`), the raw `20` terms give `0.668771`. **Borel**: `sum (-1)**n n! x**n` at `x = 0.1`: smallest term `3.6288e-4` at `n = 9`, optimal truncation error `1.77e-4`; the Borel sum `integral(0..inf) e**(-t)/(1 + 0.1 t) dt = 10 e**10 E_1(10) = 0.9156333394` (Simpson `0.9156333394`).

## 7.12 Term-by-term operations: hand-offs and guards

| Operation | Licensed by (guard predicate `TermwiseCert`) | Peer | Failure |
| :--- | :--- | :--- | :--- |
| Termwise differentiation of a power series | automatic inside `\|z - c\| < R` (rule 1; same `R`) | derivative GST | — |
| Termwise differentiation of a general series `sum f_n` | `sum f_n` converges at one point and `sum f_n'` **converges uniformly** on compact subintervals (Term-by-Term Differentiation Theorem, leaf 100); Fourier series: the series of `f` continuous, periodic and piecewise `C**1` (rule 796) | derivative GST (the derived series is planned as a new request) | `E16035` (strict) or the plan keeps the unexpanded form |
| Termwise integration | power series inside the disc (rule 2); general: uniform convergence on `[a, b]` (**Weierstrass M-test** 98, Dini 124 for monotone terms; leaf 101) or dominated/monotone convergence (nonnegative terms: Tonelli); Fourier: always valid for `f in L**1` (797) | integral engine (IST) | as above |
| Cauchy product `(sum a_n)(sum b_n)` | **Mertens** (105): one factor absolutely convergent; both absolutely convergent; Abel's theorem on Cauchy products (106: all three converge => equal); two conditionally convergent factors => product may diverge (the catalog's counterexample); power series: radius `>= min(Ra, Rb)` (rule 957) | — | `E16035` |
| Rearrangement, splitting by linearity | **absolute convergence** only (Dirichlet rearrangement 103); conditionally convergent => Riemann (102): refuse | — | `E16035` |
| Double series / interchange of sums | `sum |a_(mn)| < inf` (Pringsheim 109, Fubini-Tonelli) | — | `E16035` |
| Abel limit `lim_(x -> 1-) sum a_n x**n = sum a_n` | `sum a_n` convergent (leaves 3, 97) | limits engine | else Y10 |
| Limit-sum interchange `lim sum f_n(x)` | uniform convergence (Weierstrass M-test) | limits engine | `E16035` |

The interchange hypothesis is *planned*, not assumed: it is a sub-request of ladder Z (functions: the uniform tests of 7.9). `TermwiseCert` records which hypothesis licensed the step and enters the trail and the stamp. Example: `ln 2 = sum (-1)**(n+1)/n` from the series of `ln(1 + x)` (radius 1, boundary `x = 1` conditional by Z11) through **Abel's limit theorem**; `ln 2` is *not* obtained by naively substituting `x = 1` into a radius-1 series.

## 7.13 Multivariate and operator-valued series (rung X11)

- **Multivariate.** The convergence set of `sum c_alpha z**alpha` is a log-convex Reinhardt domain: the region stores a **polyradius family** (a convex set in `ln |z_i|` coordinates), not a single radius; truncation is by **total degree** (default) or per-variable degree (stated); the Cauchy product and Hadamard product (rule 402: radius `>= Ra Rb`) carry over; multivariate inversion is Lagrange-Good (399).
- **Matrix / operator series.** `sum c_k T**k` converges in norm if `limsup |c_k|**(1/k) rho(T) < 1` and diverges if `> 1` for `T` with an eigenvalue on the spectral circle (rule 1199), `rho(T) = lim ||T**k||**(1/k)` (Gelfand, rule 1200, limits engine; or the eigenvalues from the eigen engine). The region is an `OperatorBall`: `Neumann` (1170) `||T|| < 1` (sufficient) or `rho(T) < 1` (sharp); the exponential, sine, cosine series are entire (1168, 1175); `ln(I + A)` and `(I + A)**alpha` need `rho(A) < 1` (1173-1174). Finite closed forms bypass the series: Cayley-Hamilton reduction (1176), Lagrange-Sylvester (1177), Jordan blocks (1178), nilpotent exponential (1179), the `2 x 2` closed form (1180), Rodrigues (1181) — via the matrix and eigen engines. Lie series: BCH and Dynkin (1186-1187), Zassenhaus (1188), Magnus (1194-1195), Dyson/Peano-Baker (1192-1193), Fer (1196) carry **convergence guards** from the standard sufficient conditions (BCH `||X|| + ||Y|| < ln 2`, Magnus `integral ||A(t)|| dt < pi`), checked by the limits/integral engines on the stated norm; outside the guard the series is `Formal`.
- **Stochastic series** (P13.C01): Karhunen-Loeve (1230), Mercer (1232), Wiener chaos (1233-1235), polynomial chaos (1238): convergence is in `L**2` (or the stated norm), the plan states the **norm** with the status `Convergent`, truncation error `sum_(k>n) lambda_k` (1231); Edgeworth/Gram-Charlier/Cornish-Fisher (1249-1251) are **asymptotic** (status `Asymptotic`, no convergence claim).

## 7.14 Formal versus convergent series

Operations on the formal power-series ring `K[[x]]` (rules 943-947: composition with `g(0) = 0`, exp/log, formal derivative, Hensel/Newton lifting, Weierstrass preparation) are exact algebra and produce `status = Formal`, `region.kind = Point` (the series "evaluates" only at `z = 0`). **A formal result carries no convergence claim**; evaluating it at `z != 0` is `E16035` (`SrsConvergenceUnproved`). Promotion to `Convergent` requires a **certificate**, recorded in the stamp:

| Certificate | Meaning | Source |
| :--- | :--- | :--- |
| analytic identity | the series equals the Taylor series of a closed form analytic in a disc | X1/X2 with `g(0) = 0` and operand regions |
| majorant | `\|a_n\| <= M rho**(-n)` proved (recurrence + ratio limit, Poincare-Perron; Cauchy estimates from `max \|f\|` on a circle by interval arithmetic) | limits engine, functional-approx tree |
| Cauchy product rule | both factors have positive radius => product has radius `>= min` and the formal product agrees (rule 957) | catalog rule |
| Gevrey class | `\|a_n\| <= C A**n (n!)**s`: `s = 0` convergent, `s = 1` Gevrey-1 => Borel-summable candidate (1063), `s > 1` no standard summation | limits engine |

Example: `sum n! x**n` is formal with Gevrey-1 growth; its Borel transform is `1/(1 - t)`, singular at `t = 1` **on the positive ray**, so the series is not Borel summable for `x > 0` (Stokes line), while `sum (-1)**n n! x**n` (Borel transform `1/(1 + t)`, no singularity on the ray) is Borel summable (7.11).

## 7.15 Numeric fallback ladder with certified remainder bounds (rungs X10, Y11)

Reached when no closed form or coefficient program exists, the wish is `Value`, or the cost model prefers it. The ladder selects the **method class and the error target**; Pade/Chebyshev construction belongs to the functional-approximation tree (10.7).

| Level | Method | Chosen when | Bound |
| :-: | :--- | :--- | :--- |
| N0 | closed form / coefficient program evaluated | exists | exact (stamp inherited) |
| N1 | **truncated series + proved tail**: geometric majorant (`q < 1` from `n >= N0`), alternating (`\|R_N\| <= a_(N+1)`), integral tail (`integral(N+1..inf) f <= R_N <= integral(N..inf) f`), Cauchy estimate `\|a_n\| <= M(r)/r**n` for `\|z\| < r < R` | verdict known with a tail inequality | **rigorous** iff the threshold `N0` is *proved* (interval arithmetic for `n <= N0` + a monotonicity argument beyond), else conditional (`n0_proved = 0`) |
| N2 | coefficient extraction by the trapezoid rule on a circle (FFT) with aliasing bound `sum_(j>=1) \|a_(n+jm)\| r**(jm)` | function evaluable on a circle inside the region | rigorous if the aliasing sum is bounded by a majorant |
| N3 | Euler-Maclaurin with explicit remainder (S7) | smooth monotone summand | rigorous under the constant-sign condition |
| N4 | acceleration (Aitken, Wynn, Richardson, Levin, CVZ) with a posteriori estimate | convergent, slow | CVZ class and Stieltjes brackets only; else `err_is_rigorous = 0` |
| N5 | Borel-Pade / optimal truncation numeric | asymptotic or divergent series | rigorous only for Stieltjes / Watson classes; else heuristic |
| N6 | **Taylor-model / interval enclosure**: polynomial plus a rigorous remainder interval (Lagrange form with derivative-GST interval bounds) | analytic, region known | rigorous |
| N7 | extended-precision re-evaluation + independent method | cross-check | consistency only |

*Checked decision*: `sum_(n>=2) 1/(n (ln n)**2)` converges logarithmically, so acceleration is useless and N1 with the integral tail is used: after `10**6` terms `S_N = 2.0373603902`; the tail lies in `[1/ln(N + 1), 1/ln N]`, so **`S in [2.109742799, 2.109742804]`** (width `5.2e-9`), rigorous because `1/(n ln**2 n)` is decreasing for `n >= 2` (proved by the sign of its derivative). The result is stamped `Certified`.

---

# 8. COMPOSITION, REGIONS, TRUNCATION & VERIFICATION

## 8.1 Result composition over the tree

| Combinator | Value / form | Truncation order | Region | Status | Convergence verdict (sums) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `c * f` | `c * F` | same | same | same | same |
| `f + g`, `f - g` | jet sum | `min(mf, mg)` (7.3) | **intersection** (guaranteed); `exact` only if the limiting singularity belongs to one operand and is not cancelled | worst of the two | both converge, or the combined series is tested (a sum of two divergent series may converge: the planner does not split, 7.9) |
| `f * g` | Cauchy product | `min(mf + vg, mg + vf)` | intersection | worst | Mertens guard for infinite series (7.12) |
| `f / g` | jet quotient | 7.3 | intersection, minus the zeros of `g` (X5) | worst | — |
| `f(g(z))` | jet composition (`g(0) = 0` or re-center) | `min(mf vg, mg + (j-1) vg)` | `{z in Rg : g(z) in Rf}` | worst | — |
| `d/dz`, `integral dz` | termwise (guard 7.12) | `m -+ 1` | same radius | same | uniform convergence on compacta |
| piecewise `f` | one jet per piece / one-sided | per piece | per piece (the breakpoint belongs to the boundary of each) | per piece | per piece |
| `sum_n a_n(z)` over a Summand node | the series itself is the result; its `Variable` flag triggers the region stage | exact (closed term) | disc/annulus/half-plane from Cauchy-Hadamard or the catalog row | `Convergent` if Z decides, else `Formal` | ladder Z |
| `lim_(z -> boundary)` of a series | Abel limit (7.12) | — | boundary point | — | `sum a_n` convergent |
| infinite product `prod (1 + a_n)` | `exp(sum ln(1 + a_n))` when `a_n -> 0` and `sum \|a_n\|` converges (leaf 110); the Euler-product rows of P10.C02 by table | — | as the log series | worst | absolute convergence of `sum a_n` is the guard |

## 8.2 Region propagation: exact versus guaranteed

Every result carries an **`SrsRegion`**. Two grades travel with it: `exact = 1` (the true radius/annulus/half-plane, from a catalog row or from singularity analysis, 7.2) and `exact = 0` (a *guaranteed* lower bound such as `min(Ra, Rb)` for a sum, which can be conservative because singularities may cancel). Rules: (1) propagation uses 8.1; (2) an exact region is never inferred from operand regions alone, only from the singularity set of the *combined* expression (X5 runs after every combination whose region grade matters to a consumer); (3) parameters make the region a *program* with guards (4.5); (4) **boundary points** are never assumed convergent: absent a catalog annotation the status is `3` (unknown) and the evaluation request at a boundary point is routed through ladder Z; (5) Dirichlet series regions are half-planes with the two abscissae stated separately; Fourier/orthogonal regions are intervals *with a convergence mode*; asymptotic regions are sectors with Stokes rays; operator regions are balls in the stated norm; (6) evaluation of a plan outside its region raises `E16034`, except that the emitted code may **re-center** (analytic continuation by a chain of expansions) when the chain stays inside the domain of analyticity, flagged `Continued`.

## 8.3 Truncation policy (replaces the constant-of-integration policy)

| Policy | Meaning | Default for |
| :--- | :--- | :--- |
| `Exact` | the series is finite or has a closed general term; no truncation | polynomials, catalog closed terms, `alpha in N` binomials |
| `FixedOrder` | the user states `n`: the jet is exact through `z**(n-1)`; the stated order is reported, never silently raised | `series(f, x, c, n)` |
| `ByTolerance` | smallest order whose certified remainder at the stated evaluation region is `<= tol`; requires a remainder bound (`SrsRemainder`), else the plan refuses with `E16037` instead of guessing | `Value` wishes |
| `Adaptive` | order doubled until two consecutive certified enclosures agree to `tol`, `order_max` as the cap | numeric ladder N1-N6 |

Constants: a termwise integral carries its constant separately (`C + sum ...`, leaf 2); definite sums have none. A truncated polynomial **always travels with its order**: a plan whose result is consumed as a plain polynomial must go through `drop_order()`, which records the loss in the trail (the emitted function then has no remainder claim).

## 8.4 Verification stamps (soundness contract)

**Contract:** a result leaves Stage E only with a stamp other than `Unverified`.

| Stamp | How it is earned | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with all guards satisfied and constants bound | catalog trust (the build-time test of 18.4 re-derives every `tay` row) |
| `CoefficientChecked` | the first `K` coefficients (target `K = 8`) recomputed by an **independent route**: derivative GST `f^(n)(c)/n!`, or numeric extraction on a circle (N2), compared in exact rationals when possible | symbolic evidence on the coefficients (not a convergence proof) |
| `PointChecked` | the truncated series plus its remainder bound is compared with the direct value at `n_points` **deterministic** points (seed = hash(node id, plan hash)) strictly inside the region (margin from the boundary and from poles): `\|S_N(z) - f(z)\| <= bound + tol_stamp * max(1, \|f(z)\|)` | numerical evidence; no better than `bound` |
| `Certified` | a **rigorous** remainder (`SrsRemainder.rigorous = 1`, thresholds proved) encloses an independently evaluated value, or a Taylor model contains it | proof of the enclosure |
| `Certificate` | an exact algebraic certificate verified in rational arithmetic: Gosper `T_(k+1) - T_k = t_k`, the Zeilberger recurrence and certificate, a telescoping identity, a Lagrange-inversion coefficient identity | exact |
| `ProvenDivergent` | a test of ladder Z returned `Diverges` with its hypothesis proved (and, for a value, the witness subsequence) | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

A **stamp failure** (coefficient mismatch, point check beyond `bound + tol`, certificate not an identity) discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16033` (never in a wrong series). The stamp kinds *do not upgrade each other*: a `PointChecked` result stays `PointChecked` however many points agree. Stamps are independent per result and run as parallel tasks. The checks used by the worked examples (section 17) all pass.

## 8.5 Branch- and sector-sensitive identities

Series of multi-valued functions are tied to a branch: `ln(1 + x)`, `(1 + x)**alpha`, `sqrt(1 + x)` are the principal branches on `|x| < 1`; `asin`, `atan`, `acosh`, `W_0` likewise; Puiseux branches are returned per branch with their monodromy class (7.5). Identities valid only on a branch are **branch-guarded rewrites** (`ln(ab) = ln a + ln b` needs `ab` not crossing the cut; `sqrt(x**2) = |x|`), and the guard becomes part of the region. Asymptotic identities are tied to a **sector** (`Gamma` Stirling for `|arg x| < pi`; `erfc` for `|arg x| < 3 pi/4`; `E_1` for `|arg x| < 3 pi/2` as stated by the leaf), outside of which they are false or change by a Stokes term (7.7). Two series with different expansion centers or annuli that represent the same function are **equivalent results**; the verify step compares them on the overlap of their regions, never coefficient-wise across different centers.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **One jet, many orders**: a jet of order `N` answers every request of order `<= N` on the same hash-consed expression and center (the lower-order result is a prefix with its order reported); a new request of higher order extends the cached jet from its recurrence state instead of recomputing (the recurrences of 7.3 are incremental in the coefficient index).
- **Memoized series DAG**: results are cached by hash-cons id of `(expression, variable, center, kind, policy, wish, tol)` in `SeriesMemoCache` (container L0 per-lane / L1 shared sharded); `sin(x)` reached from two parents is one jet.
- **Hoisting** of loop-invariant requests (4.4); **vectorization** of a parametric request over loop iterations (one Horner kernel over a parameter vector).
- **Accumulation to closed form**: an accumulation loop proved to be a finite sum (4.4) whose closed form exists (Y1-Y5) is replaced by the closed form; the loop is kept as the guarded fallback for the empty-range and overflow cases.
- **Common summand sharing**: several sums of the same summand with different bounds share one antidifference (Gosper `T_k` planned once, `T_(b+1) - T_a` per request).
- **Dead request elimination**: a request whose result is unused, whose series is identically zero to the requested order (odd function on a symmetric Fourier request), or whose range is empty is removed.

## 9.2 Cost model and method dispatch

The planner estimates, per rung, `cost(r) = c_match(r) + P_pass(r) * (cost of the rest) + c_verify(r)`; the ladder order of 7.1 is the default because `c_match` grows along it. Costs in model units (target-tunable, not measurements): `c_table = 2`, `c_alg = 5 + N * nodes` (`N**2` per product-like node), `c_sing = 40` (+ peer latency), `c_rev = 30 + N**2`, `c_hol = 60`, `c_gosper = 80`, `c_zeil = 300`, `c_res = 150` (+ peer), `c_em = 60`, `c_acc = 50`, `c_borel = 120`, `c_num = 100 + 20 n_points`. The dispatch decisions that matter:

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| exact table hit, any wish | `Table` | `O(1)` |
| expansion of a composite of table functions | jets (X2) | `O(N**2)` per node, no search |
| `Value` wish, series with a *known* geometric majorant, tolerance `>= 1e-8` | numeric first (N1) | `~10-40` terms cheaper than a symbolic closed-form search |
| summand of class `G` / rational `H` / `H` hypergeometric | Y2 / Y3 before anything else | decision procedures, exact |
| slow (logarithmic) convergence (verdict by integral test) | N1 with integral tail, not acceleration | acceleration needs a smooth scale (7.15) |
| alternating, monotone, moment-class terms | CVZ / Euler (Y9) | error `(3 + sqrt 8)**(-n)` |
| divergent series with a method requested | Y10 | no convergence is claimed |
| smooth monotone summand with a cheap antiderivative (IST) | Euler-Maclaurin (Y7) | remainder from the constant-sign test |
| `ElemStatus`-style negatives (S3 "no hypergeometric antidifference") | skip Y3 on re-plan | never search a proved-negative space |
| `Undecided` after `ladder_budget` | numeric if allowed, else `E16031` | budget exhausted |

Default budgets (*target*, not measurements): ladder budget 128 rung applications and 5 ms planning wall time per request on a worker lane; `order_max` 256; `order_step` 2; `n_points` 16; `K` (coefficients re-checked) 8; hand-off wait deadline 50 ms before the plan proceeds without that rung (`E16038` recorded only if the rung was mandatory). Exceeding the *ladder or wall* budget raises `E16037` and leaves the numeric fallback available.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consed sub-expressions share jets across requests. Before planning, the **simplifier** performs only series-preserving rewrites: constant folding, `x**1 -> x`, `x**0 -> 1`, power combination, cancellation of common factors in rational expressions (gcd), `exp(a) exp(b) -> exp(a + b)`, factoring a common `z**k` out of a sum (valuation), product-to-sum for trigonometric products when it creates table hits. Every rewrite is **region-aware**: cancelling `(z - 1)` in `(z**2 - 1)/(z - 1)` removes a *removable* singularity from the region (the simplifier records the note), so the radius is computed from the *reduced* expression; the jets of the original and the reduced form must agree (checked by `CoefficientChecked`).

---

# 10. CROSS-ENGINE HAND-OFFS

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow the protocol of the IST (`IstHandoff`, [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) section 10), specialised here:

```vetra
$struct: SstHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # SstPeer: 0 Deriv, 1 Integral, 2 Limits, 3 Residue, 4 Sequences, 5 PartialFractions, 6 FuncApprox, 7 Transform, 8 Solve, 9 FactorExpand, 10 Matrix
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16038; 0: the rung is simply skipped
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals. The peer files below follow the `<catalog>-shadow-tree-engine.md` convention; the engines now all exist under these file names.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Integral Shadow Tree | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) |
| 3 | Residue engine | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) |
| 4 | Sequences engine | [`sequences-shadow-tree-engine.md`](../sequences/sequences-shadow-tree-engine.md), catalog [`sequences.md`](../sequences/sequences.md) |
| 5 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../partial-fractions/partial-fractions.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../functional-approx/functional-approx.md) |
| 7 | Transform engines (Z = generating function; Mellin = Dirichlet; Fourier = Poisson; Laplace = Borel/Watson; Hankel = Fourier-Bessel) | [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md) (+ inverse siblings) |

## 10.1 Derivative GST: coefficient re-checks and termwise derivatives

```vetra
$struct: DerivRequest { u32 expr; u32 var; u8 order; u8 want; u64 tc; }          # want: 0 plan handle, 1 symbolic expression, 2 both (the LST-style request)
$struct: DerivReply   { u32 plan; u32 expr; u8 nonvanishing; u8 status; }
$struct: TaylorCoeffRequest { u32 expr; u32 var; f64 center_re; f64 center_im; u16 n_lo; u16 n_hi; u64 tc; }   # f^(n)(c)/n! for n_lo..n_hi
$struct: TaylorCoeffReply   { u32 coeffs; u8 exact; u8 status; }                  # exact = 1: rational/symbolic; 0: floating-point
```

Used for: the **independent coefficient check** of 8.4 (`CoefficientChecked`: the derivative GST differentiates the *original* expression, the SST compares with its jet: two different routes); termwise differentiation of a series under the guards of 7.12 (the derived series is a new request); the sign of a derivative for monotonicity proofs (Z6 needs `f` decreasing, Z11 `|a_n|` nonincreasing); the Lagrange remainder `f^(N+1)(xi)/(N+1)!` interval bound for Taylor models (N6). In return the GST treats `series(...)` nodes as `Structural` and differentiates a *series result* through its `SeriesPlan` jet (the derivative of a jet is the jet of the derivative, order `m - 1`, same radius), never through the series' numeric values.

## 10.2 Integral engine: coefficient integrals, tails, term-by-term integration

The IST defines the request it sends to the SST (`SeriesRequest`/`SeriesReply`, [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.4): term-by-term integration on the disc of convergence, series evaluation of `integral(0..1) x**x dx`, asymptotic leading terms for convergence tests, series stamping with a rigorous tail. The SST answers through the **unified request/reply** of 10.3 (the IST view). In the other direction the SST sends **`IntegHandoffReq`-style integral requests** (the IST's `integrate(...)` entry through `IstAsyncService.plan`, with `IstWish` and tolerance): Fourier/orthogonal coefficients with weights (7.6), the integral test tail `integral(N..inf) f` (Z6), the Euler-Maclaurin integral term (Y7), the Borel integral and Watson/Laplace integrals (7.7), `integral` of a series term. The reply's `conv` (`Absolute`/`Conditional`/`Divergent`) is the verdict used by Z6. **Cycle guard**: a series request whose plan needs an integral whose plan needs the *same* series (a request chain with equal `request_id`) is cut at depth 2 (the inner request uses the numeric rung).

## 10.3 Limits engine: the unified `SeriesRequest`, and ratio/root/leading-term limits

Both existing peers already define a `SeriesRequest`: the IST ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.4: `expr, var, center, want, order, tol, region`) and the LST ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md) 10.2: `expr, var, point_kind, point, side, kind, order_lo, order_hi, tc`). The SST is the **owner and receiver**; its native request is a superset, and the two foreign layouts are accepted unchanged through the `view` byte:

```vetra
$struct: SeriesRequest {
    u8  view;                           # 0 native, 1 IST layout, 2 LST layout (the unused fields are zero / ignored)
    u32 expr; u32 var;
    u8  kind;                           # SrsReqKind; LST kind 0 Taylor, 1 Laurent, 2 Puiseux/asymptotic at inf, 3 with ln-terms -> Taylor, Laurent, AsymptoticInf, AsymptoticPoint;
                                        #           IST want 0 Taylor, 1 Laurent, 2 asymptotic at inf, 3 Puiseux leading term -> Taylor, Laurent, AsymptoticInf, Puiseux
    u8  point_kind; f64 point; f64 point_im; u8 side; f64 center; f64 center_im;   # LST: point_kind 0 finite, 1 +inf, 2 -inf, side 0 both / 1 right / 2 left; IST: center (real part; center_im its imaginary part); complex-point fields of the residue engine: point_kind 3 finite complex (point + i*point_im), 4 complex infinity along the ray at `point` degrees
    u8  want;                           # 0 jet, 1 leading term only, 2 region/radius only, 3 value with remainder, 4 convergence verdict
    u16 order; u8 order_lo; u8 order_hi; f64 tol;         # IST: order, tol; LST: order_lo..order_hi
    SrsRegion region;                   # IST: validity constraint on the result
    u64 tc;
}
$struct: SeriesReply {
    u32 terms;                          # coefficient program handle (IST coeff_program / LST terms)
    u8  order_reached; u32 leading_coeff; i32 leading_exp;
    u32 remainder_bound; f64 tail_bound; u8 rigorous;     # LST rigorous / IST tail_rigorous
    f64 radius; u8 radius_exact; u8 status;               # status 0 ok, 1 formal only, 2 asymptotic only, 3 no expansion (not analytic / opaque), 4 NeedMore (order cap)
    u8  conv;                           # ConvKind for want = 4
}
```

**Complex-point fields.** `point_kind` 3-4, `point_im` and `center_im` are the fields the residue engine uses ([`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md) 10.2, `SeriesRequest { center_re; center_im; ... }`, `want` 0 Taylor, 1 Laurent, 2 asymptotic at infinity, 3 Puiseux leading term; the residue engine's `center_re` is this struct's `center`); real-only requests (`point_kind` 0-2, `point_im = 0`, `center_im = 0`) behave exactly as before. The `want` of the residue engine maps to `kind` as the IST's `want` does.

For the **LST's order-tracking loop** (`order_lo..order_hi`, increase by `order_step` until the first non-vanishing coefficient appears): the SST expands numerator and denominator by 7.3 at order `order_lo`, applies the **valuation re-computation after cancellation**, and returns `order_reached`, the first non-vanishing `(leading_coeff, leading_exp)`, the remainder bound (`rigorous` only for a proved bound, upgrading the LST stamp to `SeriesProved`) and the radius. In the other direction the SST asks the **limits engine** ([`LimitRequest`/`LimitReply`](../../calculus/integral/integral-shadow-tree-engine.md), IST 10.3 definitions) for the limits of terms and ratios (Z1, Z4, Z7-Z9, the Abel limit of 7.12), for the asymptotic leading term `a_n ~ c n**(-p) (ln n)**(-q)` of a summand via its real-variable extension (Z2/Z3), and for the Tauberian coefficient bound `n a_n = O(1)` (7.11); **`limsup`/`liminf`** (root test, Cauchy-Hadamard, abscissae) are owned by the sequences engine (10.5), which uses the limits engine for the real-variable extension.

## 10.4 Residue engine: singularities, principal parts, residue sums

```vetra
$struct: SingularityRequest { u32 f; u32 var; f64 center_re; f64 center_im; u8 want; u16 max_count; u64 tc; }
# want: 0 nearest singular points sorted by distance (type: pole of order m / branch point / essential / removable), 1 principal part at the centre, 2 Laurent coefficients c_n for n_lo..n_hi in the annulus given by region
$struct: SingularityReply   { $arr[(f64, f64)] point_re_im; $arr[u8] kind; $arr[u16] order; $arr[u32] residue_expr; u32 principal_part; u8 status; }
$struct: ResidueSumRequest  { u32 f; u32 var; u8 kernel; u8 alternating; u64 tc; }          # kernel 0 pi*cot(pi z), 1 pi/sin(pi z)
$struct: ResidueSumReply    { $arr[(f64, f64)] pole_re_im; $arr[u16] order; $arr[u32] residue_expr; u32 total; u8 status; }
```

The SST **owns the radius decision and the contour condition** (as the IST owns the arc-vanishing proof): from `SingularityReply` it takes the nearest *true* singularity (removable ones are discarded by the engine's own principal-part test) and sets `SrsRegion.r_out`; for Y5 it proves that `z f(z) -> 0` uniformly on the squares through `N + 1/2` (degree test for rational `f`: `deg Q - deg P >= 2`) and then asks only for poles and residues, forming `sum_(n in Z) f(n) = -sum Res (pi cot(pi z) f(z))` (poles of `f` at integers excluded or handled with the modified principal part). The residue engine calls the SST in return for **Laurent coefficients in an annulus** and the series of local expansions (catalog [`residues.md`](../../calculus/residues/residues.md)); the order of a pole and the residue are limits `lim (z - z0)**m f(z)` (LST) and are not recomputed here.

## 10.5 Sequences engine: summands, partial sums, `limsup`

```vetra
$struct: SeqLimitRequest { u32 term; u32 index; u8 which; u64 tc; }         # which: 0 lim, 1 limsup, 2 liminf, 3 lim of ratio, 4 lim of root; (adopted unchanged by the sequences engine, [`sequences-shadow-tree-engine.md`](../sequences/sequences-shadow-tree-engine.md) 10.4, SST layout `view = 1`)
$struct: SeqLimitReply   { u8 kind; u32 value; u8 rigorous; u8 status; }    # kind as LimitReply: 0 finite, 1 +inf, 2 -inf, 3 does not exist, 4 oscillating bounded
$struct: SeqInfoRequest  { u32 term; u32 index; u8 want; u64 tc; }          # want: 0 monotonicity from N0, 1 recurrence (holonomic), 2 partial-sum asymptotics, 3 Stolz-Cesaro quotient   (adopted unchanged, sequences 10.4)
```

The reply to `SeqInfoRequest` is the sequences engine's `SeqInfoReply { monotone; n0; n0_proved; rec_order; rec_degree; rec_prog; asym; rigorous; status }` ([sequences 10.4](../sequences/sequences-shadow-tree-engine.md)); `SeqLimitReply` above is identical there. **Acceleration** (rung Y9, 7.11) is served by the sequences engine's `SeqAccelRequest` / `SeqAccelReply` (same section: `kind`, `order`, `require_proved_mode`, `tol`; reply `transformed`, `mode`, `valid`, `antilimit`, `err_estimate`, `rigorous`, `status`); `antilimit = 1` means the input was divergent, so the SST returns `Summable(method)` and never a sum (7.11).

Used for: `limsup`/`liminf` in Cauchy-Hadamard, the root test and the abscissae; **monotonicity from an index** (the *proved* thresholds of Z4, Z6, Z11, 7.15); the recurrence of a holonomic term (X4: coefficients of a function defined by `P(x) f' = Q(x) f`); partial-sum asymptotics and Stolz-Cesaro for `PartialSums` requests. The sequences engine owns **sequences**; the SST owns **series, region and summability**; the sequences engine asks the SST for the sum of a series, a summability value of a divergent sequence, and generating functions (rules 954-956).

## 10.6 Partial-fractions engine: rational summands and annuli

The SST uses the IST's `PfRequest`/`PfReply` ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.2): `want = 0` decomposition of a rational summand `R(n)` into `A/(n + a)**k` terms for S2 (telescoping pairs, the digamma sum `-sum A_i psi(1 + a_i)`), and decomposition of a rational function of `z` for the **annulus expansions** of 7.5 (each simple fraction expanded geometrically in the direction fixed by the annulus). `status != 0` (non-factorable over the coefficient field, degree over `pf_degree_max`) falls to the numeric rung.

## 10.7 Functional-approximation tree: Pade, Chebyshev, accelerators

```vetra
$struct: PadeRequest { u32 series; u16 m; u16 n; f64 x_re; f64 x_im; u8 want; u64 tc; }     # want: 0 coefficients [m/n], 1 value at x, 2 bracketing pair for a Stieltjes series
$struct: PadeReply   { u32 num; u32 den; f64 value_re; f64 value_im; f64 err_estimate; u8 rigorous; u8 stieltjes_verified; u8 status; }
$struct: ChebRequest { u32 expr; f64 lo; f64 hi; f64 tol; u16 degree_max; u64 tc; }
$struct: ChebReply   { u32 coeffs; u16 degree; f64 tail_bound; u8 rigorous; u8 status; }
```

Pade/Shanks/Wynn (Y9, rules 1074, 1136), the Chebyshev coefficients and a rigorous tail (7.6, rule 849), Remez/minimax comparison (rule 1285) and the quadrature error targets of numeric Fourier coefficients are owned by the functional-approximation tree; the SST owns the **validity conditions** (Stieltjes verification for bracketing, the region in which an approximant may be evaluated, the convergence class) and the stamp. A reply with `rigorous = 1` upgrades the stamp to `Certified`; otherwise it is `PointChecked`.

## 10.8 Transform engines

The SST uses the IST's `TransformRequest`/`TransformReply` ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5, kinds 0 Laplace, 1 Fourier, 2 InvFourier, 3 InvLaplace, 4 Mellin, 5 Hankel, 6 Z, 7 InvZ). Uses: the **Z-transform is the generating function** with `z -> 1/z` (`Z{a_n}(z) = sum a_n z**(-n)`; its region of convergence `\|z\| > R` is the SST's annulus/disc with `r_out -> 1/r_out`, and the inverse Z-transform *is* a Laurent coefficient extraction in the stated annulus: the Z engine calls the SST for it); **Mellin** for Dirichlet series and summatory asymptotics (rules 1008, 1011); **Fourier** for Poisson summation (802-803) and as the coefficient-sampling identity `c_n = f^(n/T)/T` for compactly supported functions; **Laplace** for Watson's lemma and Borel integrals; **Hankel** for Fourier-Bessel series (rules 860-861). Transform replies carry their own strip/region, which becomes an operand region (intersection rule of 8.1).

## 10.9 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of a denominator, `f'(w) = 0` | nearest zeros/poles for radii, critical values for reversion regions (7.4), breakpoints of piecewise expressions |
| Factor/expand engine | factorization over `Q(params)` | denominators for class `R`, valuation extraction, the `H`-term ratio reduction |
| Matrix / eigen engines | spectral radius, eigen decomposition, `f(A)` closed forms | operator series regions and closed forms (7.13) |

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `ser_summary(def_id, typed_ast_hash, series_tree_sha)`. A callee used as an expanded expression or summand is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; recursion iterates `depends_on_param` to a fixed point (monotone, finite lattice); a recursive definition that is a linear recurrence is handed to X4.
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's SST, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; a **Series Tree epoch/SHA change** (new or patched rule) invalidates exactly the SSTs that used a changed leaf (the SST records `rule` ordinals; the patch lists retired ordinals); a **peer SHA change** (10) invalidates the plans that used that peer's rules.
- **Cache keys** include the Series Tree SHA-256 and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one SST per instantiation; rule programs are shared through the Series Tree's hash-consing, so N instantiations cost N small arrays, not N rule compilations.
- **Stale numeric results**: a plan that fell to the numeric ladder records its tolerance, order cap and seed; changing any of them invalidates only that plan.

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, depends_on_param, plan handles, region programs
    ClassSeriesSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params }
for each $ppl P:
    stages = P.stage_list
    for each stage with a request: plan with the stage's own SST; edges propagate regions/orders only
```

A method whose requests are symbolic in `$param` fields can be **differentiated analytically** by the GST through the jets (the coefficient program is differentiable in the parameters) and the sum's parameter derivative is again a series under the **uniform-convergence guard** of 7.12 on compact parameter sets: for a partition function `Z(beta) = sum_n e**(-beta E_n)` the derivative `-sum E_n e**(-beta E_n)` is valid on `beta >= beta0 > 0` by the Weierstrass M-test when `E_n` grows at least linearly; a class method exposing `energy`, `partition_function`, `generating_function` or `kernel` is scanned for such closed forms (geometric / theta / hypergeometric). Methods with accumulation loops over `$param`-dependent bounds are planned as parametric finite sums (closed form in the parameter if Y1-Y5 decide it).

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `sst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `sst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `sst_region` | `(request_id)` | matched expression / summand | no |
| `sst_jet_level[h]` | `(request_id, h)` | level `h-1` jets | no |
| `sst_rung[k]` | `(request_id, technique, attempt)` | region; sub-request results | no |
| `sst_handoff[e]` | `SstHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `sst_verify` | `(result_id)` | result; derivative/integral hand-off | no |
| `sst_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `sst_plan` | `(def_id, request, wish, policy, tol, O)` | verified results | no |
| `sst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `Gosper` and `Telescoping` on a rational summand, or `Table` jets and `NumericY` for a `Value` wish) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per Series Tree SHA |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`; jet products above `fft_threshold` use the shared FFT service. Compile-side work obeys the host engines' **background budget** (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16037` with `queue_full` detail), never unbounded growth. Hand-off tasks use their own bounded ring per peer.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST and the container's `SeriesEpochGuard`); a hot reload, REPL redefinition, Series Tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic partial sum with the cheapest proved tail (N1)** while the symbolic plan compiles, flagged `Numeric`; it never blocks the executing routine and never presents the interim number as exact.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `SER_*` opcode group (PENDING CONVENTION: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`; the GST proposes `0x70..0x7F`, the IST `0x80..0x8F`, the LST `0x90..0x9F`; this spec proposes `0xA0..0xAF` for `SER_EVAL_JET`, `SER_HORNER`, `SER_CLENSHAW`, `SER_REGION_GUARD`, `SER_STOKES_GUARD`, `SER_TRUNC`, `SER_SUM_CLOSED`, `SER_PARTIAL_SUM`, `SER_TAIL_BOUND`, `SER_ACCEL`, `SER_SUMMABLE`; sibling engines written in parallel may propose the same range, resolved at adoption).
- **Tier-2**: stencils for `SER_HORNER` / `SER_CLENSHAW` (coefficient-array evaluation, copy-and-patch) and `SER_PARTIAL_SUM` (compensated or pairwise summation kernel).
- **Tier-3**: closed forms and jets enter the sea-of-nodes graph, so vectorization, LICM and strength reduction apply; Horner/Clenshaw kernels are vectorized across `z`-vectors and parameter vectors.
- **Deopt**: a guard on region membership (`SER_REGION_GUARD`) that fails (the evaluation point left the disc/annulus/sector) raises `$deopt` to Tier-1, which re-centers (a chain of expansions inside the domain of analyticity), evaluates the other piece, or runs the numeric fallback; the plan is re-specialized in the background. `SER_STOKES_GUARD` never re-centers across a Stokes ray.

## 12.6 Determinism

SST node numbering is the AST id; region dense indices are assigned in post-order; sets are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `SrsTechnique` value among *verified* results, then smallest coefficient-program size, then hash-cons id), never by completion order; point-check samples and Monte Carlo streams come from a **deterministic PRNG seeded by (node id, plan hash)**; floating-point summation kernels use a fixed association order (pairwise tree by index) independent of lane count. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, SUMMATION KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [z]) -> value` (jet evaluation by Horner/Clenshaw, closed form, or summation kernel); for `Symbolic` wishes also the coefficient program / expression handle | region guard (`SER_REGION_GUARD`) and error `E16034` on violation; the truncation order and remainder bound are part of the returned record, not discarded |
| Derivative / Integral / Limit shadow trees | jets, `SeriesReply` records, `TermwiseCert` | order and `rigorous` flags (10.1-10.3) |
| Sequences / Z-transform engines | generating functions, summability values, annulus expansions | status never upgraded |
| Symbolic algebra / simplifier | expression handle + region + status + stamp | stamp is never upgraded |
| `$std::advmath` series-approx solvers | coefficient programs with error targets | `err_bound`, `err_is_rigorous`, seed |
| Documentation / query tooling | the technique trail (`--emit=ser-trace`) | deterministic order |

## 13.2 VIR `ser.*` group (PENDING CONVENTION)

`ser.jet` (coefficient program + order), `ser.horner`, `ser.clenshaw` (Chebyshev/orthogonal series), `ser.region_guard`, `ser.stokes_guard`, `ser.trunc` (order and remainder record), `ser.sum_closed`, `ser.partial` (compensated partial sum), `ser.tail` (certified tail bound), `ser.accel`, `ser.summable` (method tag + value). These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*` group; value-producing ops fold under constant propagation **only** when the stamp is `Certified`, `Certificate` or `Tabulated`.

---

# 14. PUBLIC API (`$std::tree::series::shadow`)

```vetra
at $env:$path::$default <- "std.tree.series" get { "SeriesTree", "SeriesEmitter", "PadeAccel", "SeriesEpochGuard", "SeriesMemoCache", "ExprDag" }
# SeriesTree, SeriesEmitter, PadeAccel, SeriesEpochGuard are named by the container; SeriesMemoCache and ExprDag are PENDING CONVENTION (same role as IntegMemoCache / ExprDag of the integral container)

$struct: SstConfig {
    $field: u32 max_region_nodes;          # safety cap, default 4_194_304
    $field: u32 inline_budget;             # callee inline threshold (VIR cost units)
    $field: u16 ladder_budget;             # rung applications per request (default 128, target)
    $field: u16 order_max;                 # largest truncation order any plan may request (default 256)
    $field: u8  order_step;                # increase when leading terms cancel (default 2)
    $field: u16 fft_threshold;             # product size above which FFT/Karatsuba is used (default 64)
    $field: u8  n_points;                  # point-check samples (default 16)
    $field: u8  coeff_checks;              # coefficients re-derived by an independent route (default 8)
    $field: f64 tol_stamp;                 # point-check tolerance (default 1e-9)
    $field: u8  default_policy;            # TruncPolicy for requests that do not state one
    $field: u8  strict;                    # 1 = convergence/guard uncertainty is an error
    $field: u8  allow_numeric_fallback;    # numeric ladder when the symbolic ladders fail
    $field: u8  allow_unverified;          # 1 = publish Unverified results (flagged, never cached in L1)
    $field: u8  numeric_first;             # 1 = enable the numeric-first rule of 9.2
    $field: u32 lanes_pow2;                # 2^k matching lanes
    $field: u32 max_eval_text_bytes;       # $eval text cap
}

$cls: "SstRuleAutomaton" {                 # compiled RegexSet of transitions
    $static $method: "compile"(&SeriesTree tree, &RegexLimits limits) -> $handle[Result[$own SstRuleAutomaton, SstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];                                                                      # RegexSet.matches
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "SeriesShadowTree" {                 # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[SstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"region_of"($self_ref, u32 request_node) -> &SrsRegion;
    $mtd:"jet_of"($self_ref, u32 ast_id) -> Option[&SrsSeries];
    $mtd:"summary"($self_ref) -> &FunctionSeriesSummary;
}

$cls: "SstBuilder" {
    $static $method: "new"(&SeriesTree tree, &SstRuleAutomaton automaton, SstConfig cfg) -> SstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[SeriesShadowTree, SstError]];       # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[SeriesShadowTree, SstError]];             # regex lexer path
}

$cls: "SstPlanner" {
    $static $method: "new"(&SeriesTree tree, &SstPeers peers) -> SstPlanner;
    $async $mtd:"plan"($self_ref, &SeriesShadowTree sst, u32 request_node, SrsWish wish, u8 policy, f64 tol, u64 tc) -> $handle[Result[SeriesPlan, SstError]];   # stages D-E
    $async $mtd:"convergence"($self_ref, &SeriesShadowTree sst, u32 request_node, u64 tc) -> $handle[Result[SeriesResult, SstError]];                       # ladder Z only
}

$struct: SstPeers {                        # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle integral; $field: $handle limits; $field: $handle residue; $field: $handle sequences;
    $field: $handle partial_fractions; $field: $handle func_approx; $field: $handle transform;
}

$cls: "SstEmitter" {
    $static $method: "new"(&SeriesEmitter emitter, &PadeAccel accel) -> SstEmitter;
    $async $mtd:"emit_vir"($self_ref, &SeriesPlan plan, u64 tc) -> $handle[Result[$buf[u8], SstError]];                         # ser.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &SeriesPlan plan, u64 tc) -> $handle[Result[$buf[u8], SstError]];                    # Tier-1 SER_* ops
    $async $mtd:"emit_kernels"($self_ref, &SeriesPlan plan, u64 tc) -> $handle[Result[$arr[u32], SstError]];                    # Tier-2/3 kernel ids (Horner, Clenshaw, partial sum)
}

$cls: "SstAsyncService" {                  # query-cached async front
    $static $method: "start"(&SeriesTree tree, SstPeers peers, SstConfig cfg) -> SstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionSeriesSummary, SstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, SrsWish wish, u8 policy, f64 tol, u64 tc) -> $handle[Result[SeriesPlan, SstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, SrsWish wish, u8 policy, f64 tol, u64 tc) -> $handle[Result[SeriesPlan, SstError]];   # $eval path, canonical-hash cached
    $async $mtd:"expand"($self_ref, SeriesRequest req) -> $handle[Result[SeriesReply, SstError]];                              # called by the integral and limit shadow trees (unified request, 10.3)
    $async $mtd:"verdict"($self_ref, u32 term_expr, u32 index, u64 tc) -> $handle[Result[ConvKind, SstError]];                 # ladder Z for peers
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                   # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> SeriesPlanGuard;                                                                    # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> SstStats;
}

$cls: "SeriesPlanGuard" {                  # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &SeriesPlan;
}

$struct: SstStats { u64 functions; u64 requests; u64 phf_hits; u64 regex_candidates; u64 regex_verified; u64 handoffs; u64 handoff_timeouts;
                    u64 jets_built; u64 closed_forms; u64 numeric_plans; u64 stamp_failures; u64 inconclusive_verdicts; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `sst_request_lifecycle_fsm`

```vetra
$struct: $state_sst_unseen        { $id: 0; u64 def_id; }
$struct: $state_sst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_sst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_sst_region        { $id: 3; u32 requests; u32 singular_points; }
$struct: $state_sst_jets          { $id: 4; u32 level; u32 order_needed; }
$struct: $state_sst_planning      { $id: 5; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_sst_awaiting      { $id: 6; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_sst_verifying     { $id: 7; u32 result_id; u8 stamp_kind; }
$struct: $state_sst_planned       { $id: 8; u32 n_results; u64 cost_estimate; }
$struct: $state_sst_emitted       { $id: 9; u64 plan_hash; }
$struct: $state_sst_stale         { $id: 10; u64 old_plan_hash; u32 pins; }
$struct: $state_sst_failed        { $id: 11; str error_code; u32 node; }

$stmac: ($name <- "sst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_sst_unseen;

    $transition: ($from <- &$state_sst_unseen,      $to <- &$state_sst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_sst_classifying; }
    $transition: ($from <- &$state_sst_classifying, $to <- &$state_sst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_sst_matching; }
    $transition: ($from <- &$state_sst_matching,    $to <- &$state_sst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_sst_matching; }
    $transition: ($from <- &$state_sst_matching,    $to <- &$state_sst_region,      $guard <- (all_levels_matched == true))     { $current_state <- &$state_sst_region; }
    $transition: ($from <- &$state_sst_region,      $to <- &$state_sst_jets,        $guard <- (region_done == true))            { $current_state <- &$state_sst_jets; }
    $transition: ($from <- &$state_sst_jets,        $to <- &$state_sst_jets,        $guard <- (next_jet_level_ready == true))   { $current_state <- &$state_sst_jets; }
    $transition: ($from <- &$state_sst_jets,        $to <- &$state_sst_planning,    $guard <- (jets_propagated == true))        { $current_state <- &$state_sst_planning; }
    $transition: ($from <- &$state_sst_planning,    $to <- &$state_sst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_sst_planning; }
    $transition: ($from <- &$state_sst_planning,    $to <- &$state_sst_jets,        $guard <- (need_more_order == true))        { $current_state <- &$state_sst_jets; }
    $transition: ($from <- &$state_sst_planning,    $to <- &$state_sst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_sst_awaiting; }
    $transition: ($from <- &$state_sst_awaiting,    $to <- &$state_sst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_sst_planning; }
    $transition: ($from <- &$state_sst_planning,    $to <- &$state_sst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_sst_verifying; }
    $transition: ($from <- &$state_sst_verifying,   $to <- &$state_sst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_sst_planning; }
    $transition: ($from <- &$state_sst_verifying,   $to <- &$state_sst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_sst_planned; }
    $transition: ($from <- &$state_sst_planning,    $to <- &$state_sst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_sst_failed; }
    $transition: ($from <- &$state_sst_planned,     $to <- &$state_sst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_sst_emitted; }
    $transition: ($from <- &$state_sst_emitted,     $to <- &$state_sst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_sst_stale; }
    $transition: ($from <- &$state_sst_stale,       $to <- &$state_sst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_sst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8213..E8220` ([`series-tree-container.md`](./series-tree-container.md) section 13: `SeriesRuleNotFound` E8213, `SeriesOutsideRadius` E8214, `SeriesCatalogCorruptError` E8220) are *tree-lookup* errors and are carried unchanged inside `SstErrorDetail`; regex `E9290..E9299` (carried inside `SstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails. The SST's own errors use the assigned block **`E16031..E16038`** (the integral engine owns `E16001..E16008`, the limits engine `E16011..E16018`; no overlap); the range `E16039..E16099` is **left unused** for later SST extensions.

> **PENDING CONVENTION**: `SstError` -> `E16031..E16038` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16031..E16038")
$enum: SstError : u16 {
    SstNoMethod,               # E16031: ladders exhausted (or closed form Undecided / proved absent) with numeric fallback disabled, or an Opaque expression without @ser_rule
    SstDivergent,              # E16032: series proved divergent (ladder Z), or a sum was requested of a divergent series without a summability method
    SstVerifyFailed,           # E16033: every candidate result failed its verification stamp (coefficient mismatch / point check beyond the bound / certificate not an identity)
    SstOutsideRegion,          # E16034: plan evaluated outside its disc / annulus / half-plane / sector, on a Stokes ray, or on a boundary point whose convergence is unknown (strict)
    SstConvergenceUnproved,    # E16035: convergence claim requested for a formal series, or a term-by-term / rearrangement / Cauchy-product / interchange guard could not be established; Inconclusive verdict in strict mode
    SstTextError,              # E16036: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    SstBudgetExceeded,         # E16037: ladder budget, wall-time budget, order_max, ByTolerance without a remainder bound, build-queue backpressure or region-size cap exceeded
    SstHandoffFailed           # E16038: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: SstErrorDetail { u32 code; str error_id; u32 node; u8 rung; u8 conv_test; str message; }       # rung = SrsTechnique where the failure occurred (255 = n/a)
$struct: SstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| Symbolic wish, closed form `Undecided`, nothing in the catalog | `E16031` |
| `sum_(n>=1) 1/n` requested as a value; `sum 2**n` requested without a method | `E16032` (with `Abel`/`Borel` requested: `Summable`, not an error) |
| Series coefficients disagree with the derivative-GST re-derivation | `E16033`; candidate discarded, ladder continues first |
| Evaluating the `ln(1 + x)` plan at `x = 1.5`; the `E_1` plan on a Stokes ray; `1/(1 - a x)` plan at `\|a x\| >= 1` | `E16034` (`SER_REGION_GUARD` / `SER_STOKES_GUARD`) |
| `sum n! x**n` evaluated at `x = 0.1` as a convergent series (formal) | `E16035` |
| Termwise differentiation of a series with no uniform-convergence proof; rearranging `sum (-1)**(n+1)/n`; `strict` and the ladder ends `Inconclusive` | `E16035` |
| `$eval` text too long / un-lexable | `E16036` |
| 128 rung applications, `order_max`, or `ByTolerance` without a remainder bound | `E16037` (numeric fallback still available where a bound exists) |
| Mandatory residue or integral call timed out | `E16038` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { SrsReqKind, SrsNodeKind, SrsMatchSource, SrsTechnique, SrsConvTest, ConvKind, SeriesStatus, SrsRegionKind, SrsBoundKind, SrsStampKind, SrsWish, TruncPolicy, SrsFlag, SstError },
    $struct: { SstNodeHot, SstNodeCold, SrsRegion, SrsRemainder, SrsStamp, SrsSeries, SrsStep, SeriesResult, SeriesPlan, FunctionSeriesSummary, SstConfig, SstStats,
               SstHandoff, DerivRequest, DerivReply, TaylorCoeffRequest, TaylorCoeffReply, SeriesRequest, SeriesReply, SingularityRequest, SingularityReply,
               ResidueSumRequest, ResidueSumReply, SeqLimitRequest, SeqLimitReply, SeqInfoRequest, PadeRequest, PadeReply, ChebRequest, ChebReply,
               SstErrorDetail, SstMatchError, SstPeers,
               $state_sst_unseen, $state_sst_classifying, $state_sst_matching, $state_sst_region, $state_sst_jets, $state_sst_planning, $state_sst_awaiting,
               $state_sst_verifying, $state_sst_planned, $state_sst_emitted, $state_sst_stale, $state_sst_failed },
    $obj:    { SstRuleAutomaton, SeriesShadowTree, SstBuilder, SstPlanner, SstEmitter, SstAsyncService, SeriesPlanGuard },
    $stmac:  { sst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (exact `fractions` for coefficients and certificates, `decimal` at 60 digits for `E_1`, direct summation with explicit tails, Simpson for the Borel integral); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — a class with a `$param` field: product and composition with order and region tracking

```vetra
$cls: "ProfileField" {
    $field: $param[float64] a;                                             # damping parameter, a != 0 assumed by the region program

    $mtd:"profile"($self_ref, f64 x) -> f64 { $ret series(exp(x) / (1.0 - self.a * x), x, 0.0, 9)(x); }     # product of two jets
    $mtd:"wave"($self_ref, f64 x) -> f64 { $ret series(exp(sin(x)), x, 0.0, 9)(x); }                       # composition, order rule 7.3
}
```

| id | node / flat line | class | technique / rule | `src` | result |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `call:exp/1 V` | `E` | table row `e**x -> sum x**n/n!, all x` (jet `1/n!`, order exact, entire) | `PhfExact` | `Tabulated` |
| 2 | `mul/2 W V` -> `L`; `sub/2 C1 L` -> `L`; `div/2 C1 L` | `A` | geometric row 12 with rescaling `a**n x**n`, radius `1/\|a\|` | `RegexFusion` | `Tabulated` |
| 3 | `div/2 E A` (product jet, `exp(x) * 1/(1 - a x)`) | `A` | X2: Cauchy product of the operands truncated to the requested order 9 (`FixedOrder`; both jets have closed terms), `c_n = sum_(k=0..n) a**k/(n-k)!`, order `min(9 + 0, 9 + 0) = 9`; region: intersection of `entire` and `\|x\| < 1/\|a\|`; X5 confirms the exact radius `1/\|a\|` (the pole `x = 1/a` is a true pole) | `Structural` | region **program** of `a` |
| 4 | `call:sin/1 V` -> `E`; `call:exp/1 E` | `A` | X2 composition with `g = sin x` (`vg = 1`) and `f = exp` (`j = 1`), both truncated to order 9: order `min(9, 9 + 0) = 9`; entire, `exact = 1` | `Structural` | coefficients `1, 1, 1/2, 0, -1/8, -1/15, -1/240, 1/90, 31/5760` |

Numbers (`a = 0.5`, `x = 0.3`): radius `1/a = 2` (region program `r = 1/|a|`, infinite at `a = 0`, cases split in the plan; the coefficient ratio `c_41/c_40 = 0.5 = a` agrees with the Cauchy-Hadamard limit). The order-9 partial sum (terms through `x**8`) is `1.5880688512`, the exact value `exp(0.3)/(1 - 0.15) = 1.5880691854`, error `3.3e-7`; the **rigorous** remainder (coefficients `c_n <= e` for `a <= 1`, hence `|R_8| <= e x**9/(1 - x)`) is `7.6e-5`, so the result carries `SrsBoundKind::GeometricTail`, `rigorous = 1`, stamp `Certified` (the enclosure contains the independently evaluated value). `wave(0.3)`: order-9 partial sum `1.3438252456`, exact `exp(sin 0.3) = 1.3438252437`, error `1.9e-9`, stamp `CoefficientChecked` (the derivative GST re-derives the first 8 coefficients) plus `PointChecked`. The guard `\|a x\| < 1` becomes `SER_REGION_GUARD`; in `strict` mode a call with `a x = 1.2` is `E16034` at run time.

## 17.2 Example B — fused/composite recognition: the Bernoulli generating function and a radius by singularity analysis

`series(x / (exp(x) - 1), x, 0, 13)`: flat lines `call:exp/1 V` -> `E`; `sub/2 E C1` -> `Fem1`; `div/2 V Fem1` -> **`K(x/(e**x - 1))`**, catalog leaf 268 (`sum B_n x**n/n!`, `B_1 = -1/2`, radius `2 pi`). The denominator has valuation 1 (`exp(x) - 1 = x + ...`) and the numerator valuation 1: the quotient rule of 7.3 gives valuation 0 and order `13`. Singularity analysis (X5): the solve engine returns the zeros of `exp(z) - 1`, `z = 2 pi i k`; `k = 0` is removable (the principal part of the quotient vanishes), the nearest true poles are `+-2 pi i`, so **radius `2 pi = 6.2832`**, `exact = 1`. A coefficient-only estimate is *not* used: `|B_n/n!|**(-1/n)` gives `5.8618` at `n = 10` and `5.9304` at `n = 12`, approaching `2 pi` slowly, so a numeric radius from 12 coefficients would be wrong in the second digit. Coefficients `B_0..B_12 = 1, -1/2, 1/6, 0, -1/30, 0, 1/42, 0, -1/30, 0, 5/66, 0, -691/2730` (exact rationals); at `x = 1` the partial sum through `x**12` is `0.5819767069` and `1/(e - 1) = 0.5819767069` (difference `1.3e-11`). Stamps: `Tabulated` (leaf 268) and `CoefficientChecked` (the derivative GST differentiates the original quotient; its Taylor coefficients at 0 come out as the same rationals). Evaluating the plan at `x = 7` is `E16034`.

## 17.3 Example C — equality marker and the failing-marker case with truncation tracking

`series(sin(x) * sin(x), x, 0, 10)` produces `call:sin/1 V` -> `Fsin`, `mul/2 Fsin =`. The pattern `^mul/2 F[a-z]+ =$` (no back-reference) selects leaf 249 (`sin(x)**2 -> sum (-1)**(n+1) 2**(2n-1) x**(2n)/(2n)!`, entire) instead of a generic Cauchy product; verify confirms hash-cons equality of the two operands. The coefficients of the Cauchy product of the truncated factors agree with the leaf through `x**9` (exact rationals). **Failing marker**: `series(sin(x) * sin(2*x), x, 0, 10)` gives `mul/2 Fsin Fsin2`; the marker is false, the leaf is not a candidate, no key matches, and the ladder runs X2: `sin x` and `sin 2x` jets each with valuation 1 and order 9 (`rho = 8` slots), product valuation 2, **order `min(9 + 1, 9 + 1) = 10`**, coefficients `2 x**2 - (5/3) x**4 + (91/180) x**6 - (41/504) x**8` (the odd ones vanish, so the product is known through `x**9`). The simplifier's product-to-sum rewrite `sin x sin 2x = (cos x - cos 3x)/2` (9.3) gives the same coefficients, so `CoefficientChecked` holds with *two independent routes*. Sharpness of the order: the truncated product's `x**10` coefficient is `127/18900` while the true one is `7381/907200`. Point check at `x = 0.4`: `sin(0.4) sin(0.8) = 0.2793516198`; the series through `x**9` gives `0.2793507759`, error `8.4e-7`, equal (to the sign pattern of the next terms) to the order-10 term `7381/907200 * 0.4**10 = 8.5e-7`; the plan's stated remainder `O(x**10)` is therefore honest, and the stamp is `PointChecked` with `max_rel_err = 3.0e-6`.

## 17.4 Example D — `$eval` text through the regex lexer: a decided sum and a formal series

```vetra
$async $fn:"repl_series"(&SstAsyncService svc, u64 tc) -> Result[SeriesPlan, SstError] {
    $var: $handle[Result[SeriesPlan, SstError]] h <- svc.eval_plan("sum_(n>=1) 1/(n*(n+1)*(n+2))", SrsWish::Both, TruncPolicy::Exact, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> ladders Z, Y -> verify, cached by canonical token hash
}
```

Tokens: `sum_ KEYWORD`, `( OP`, `n IDENT`, `>= OP`, `1 NUMBER`, `) OP`, `1 NUMBER`, `/ OP`, `( OP`, `n IDENT`, `* OP`, ... The Pratt parser yields an `InfiniteSum` request; the catalog leaf 135 hits (`= 1/4`). Ladder Z (verdict): Z1 `a_n -> 0` inconclusive; Z2 not a pure table series; **Z3** limit comparison with `n**(-3)`: `a_n n**3 -> 1`, converges absolutely (`p = 3 > 1`). Ladder Y: **Y2** partial fractions `a_n = (1/2)/n - 1/(n+1) + (1/2)/(n+2)`; the coefficient sum is `0`, so the digamma form `-sum A_i psi(1 + a_i)` gives `-( (1/2) psi(1) - psi(2) + (1/2) psi(3) ) = 1/4`; the exact partial sum is `S_N = 1/4 - 1/(2(N+1)(N+2))` (identity verified in rationals for `N = 1000`: `0.2499995015`, remainder `4.985e-7`), stamp `Certificate`. Value `0.25`, `ConvKind::Absolute`, `closed_decided = 1`.

Second text: `"sum n!*x**n"`: the `conv` row (radius 0). Z4 ratio: `|a_(n+1)/a_n| = (n+1)|x| -> inf` for every `x != 0`, so the series **diverges for all `x != 0`**; the coefficients are Gevrey-1 (`n! <= C A**n n!`, `A = 1`), so the plan returns `status = Formal`, `region.kind = Point`, `ConvKind::FormalOnly`. Asking for its value at `x = 0.1` as a sum is `E16035`; asking for `Summable(Borel)` of the sign-alternating variant `sum (-1)**n n! x**n` gives `integral(0..inf) e**(-t)/(1 + 0.1 t) dt = 0.9156333394` (Simpson `0.9156333394`; closed form `10 e**10 E_1(10)`), status `Summable`, never `Convergent`.

## 17.5 Example E — no closed form: the certified numeric rung and the test invariants

`series_value(sum_(n>=2) 1/(n*ln(n)**2))`, wish `Value`, `tol = 1e-8`. Ladder Z: Z1 inconclusive, **Z2 Bertrand** (`p = 1`, `q = 2 > 1`, leaf 86): converges absolutely. Ladder Y: Y1 no row; Y2 not geometric/rational; Y3 not hypergeometric (`ln n` in the term: outside the decided class of 7.10); Y7 would need `integral 1/(x ln**2 x) = -1/ln x` (IST) and is dominated by the cheaper tail below; so **N1 with the integral-test tail**: terms up to `N = 10**6` sum to `2.0373603902`; the proved inequalities `1/ln(N+1) <= R_N <= 1/ln N` (decreasing `f`, leaf 83) give **`S in [2.109742799, 2.109742804]`**, width `5.2e-9 < tol`; stamp `Certified`, `err_bound = 2.6e-9`, `err_is_rigorous = 1`. Independent check with `N = 10**5`: the enclosure `[2.109742764, 2.109742839]` contains the first one (nested, as required). Acceleration is *not* used: the convergence is logarithmic and Aitken's/Euler's preconditions fail. The inconclusive tests of the invariant (7.9) report ratio `0.99987830` at `n = 10**4` (`0.9999988552` at `10**6`), root `0.99863583`, Raabe `1.21716` / `1.14476` (approaching `1` from above), Bertrand ratio `2.000111` / `2.0000011` (`B = 2 > 1`); none contradicts Z2.

## 17.6 Example F — asymptotic series: optimal truncation, remainder and the Stokes flag

`asymptotic(exp_integral_e1(x), x, inf, 40)` at `x = 10`. Catalog leaf 1088: `E_1(x) ~ (e**(-x)/x) sum_(n>=0) (-1)**n n!/x**n`, `|arg x| < 3 pi/2`, status `Asymptotic`, region `Sector` (`|arg x| < 3 pi/2`), Stokes rays inside the sector recorded from rule 1069 (the SST never applies the Stokes smoothing, so coefficients of exponentially small terms are not claimed). Gevrey-1 growth with `A = 1`: the smallest term is at `n ~ A x = 10`, size `n!/10**n = 3.6288e-4` at `n = 9` and `n = 10` (equal). The remainder kind `FirstOmitted` is **rigorous** because the series belongs to the Stieltjes class (`E_1(x) = e**(-x) integral e**(-t)/(x + t) dt`, rule 1075) and `x > 0`: the error has the sign of the first omitted term and magnitude at most that term. Truncating after `n = 9`: approximation `4.15616526e-6`, `E_1(10) = 4.15696893e-6` (60-digit series), error (approximation minus true) `-8.04e-10`, bound `1.647e-9`: the bound holds, and the true value exceeds the truncation by an amount with the sign of the first omitted term (positive, `n = 10`). Other truncations give larger errors (`+3.5e-9` after `n = 4`, `+8.4e-10` after `n = 8` or `10`, `+5.9e-9` after `n = 16`, `+7.4e-8` after `n = 20`). A request with `|arg x| >= 3 pi/2` is `E16034`; a request exactly on a Stokes ray recorded from rule 1069 carries the flag `Stokes` (no smoothing is applied, the subdominant term is not claimed). The Grandi row: Cesaro mean `0.5`, Abel `0.50025012` at `r = 0.999` (`= 1/(1 + r)`), status `Summable`, no Tauberian upgrade since `n a_n` is unbounded.

## 17.7 Example G — closed-form summation decisions: Gosper, the negative case, a residue sum, Euler-Maclaurin

`accumulate`: `$for k in 1..n { s += k * factorial(k); }` is recognized as `FiniteSum` (4.4); class `H` (`t_(k+1)/t_k = (k+1)**2/k`). **Y3 Gosper** returns `T_k = k!` (`R(k) = 1/k`); the certificate `T_(k+1) - T_k = (k+1)! - k! = k k!` is verified exactly (`k = 1..29`), stamp `Certificate`, so the loop is replaced by `(n+1)! - 1` (`n = 10`: `39916799`, equal to the loop). **Negative case**: `sum 1/k` is class `H` with ratio `k/(k+1)`; Gosper proves *no hypergeometric antidifference*, `closed_decided = 2` for the Gosper question only; the partial sums are the catalog object `H_n` (ratios `3/2, 11/9, 25/22, ...` are not rational in `n`), reported as a named function, and the infinite sum is `Divergent` by Z2 (`p`-series, `p = 1`). **Y5 residue sum**: `sum_(n>=1) 1/(n**2 + 1)`: the contour condition holds (`deg Q - deg P = 2`), the residue engine returns poles `+-i` with residues of `pi cot(pi z)/(z**2 + 1)` equal to `-pi coth(pi)/2` each, so `sum_(n in Z) = pi coth pi = 3.1533480949` and `sum_(n>=1) = (pi coth pi - 1)/2 = 1.0766740475` (leaf 177; direct sum to `2*10**6` plus the tail `pi/2 - atan(N)`: `1.0766740475`, agreeing to `1.3e-13`), stamp `Certified` (the closed form lies in the direct-sum enclosure with the integral-test tail). **Y7 Euler-Maclaurin** (a `Value` request for `zeta(2)` at `N = 10`): `sum_(k=1..9) 1/k**2 + 1/10 + 1/200 + 1/6000 - 1/3000000 + 1/420000000 = 1.64493406688`, `pi**2/6 = 1.64493406685`, error `+3.26e-11`; the constant-sign condition holds (derivatives of `x**(-2)` alternate and decrease), so the first omitted term `-3.33e-11` bounds the error: stamp `Certified`.

## 17.8 Example H — regions: annuli, a reversion radius, a Bernstein ellipse and a modular identity

`series(1/(z*(z - 1)), z, 0, 6)` has two annuli (leaves 49-50): on `0 < |z| < 1` the Laurent series is `-sum_(n=-1..inf) z**n` (valuation `-1`, `exact`, `Annulus`): at `z = 0.5` it is `-(2 + 1 + 0.5 + ...) = -4` and the function is `-4`; on `|z| > 1` it is `sum_(n>=2) z**(-n)`: at `z = 2` both are `0.5`. A request at `|z| = 1` is `E16034` (the singularity is on the circle). **Reversion**: the inverse of `y = x e**x` (`f'(-1) = 0`, critical value `-1/e`) is `W_0(y)`, region `|y| < 1/e = 0.3679`: the coefficient ratio `c_(n+1)/c_n` of `n**(n-1)/n!` is `2.358`, `2.639`, `2.678` at `n = 10, 50, 100`, approaching `e`; at `y = 0.3` the series sum `0.2367553108` equals the Newton solution of `w e**w = 0.3` (`0.2367553108`). **Chebyshev**: `1/(2 - x)` has its pole at `z* = 2`, Bernstein parameter `rho = 2 + sqrt 3 = 3.7321`, exact coefficients `a_k = 2 rho**(-k)/sqrt 3` (a numeric cosine transform gives `a_5 = 0.0015948933`, `a_10 = 2.2029e-6`, equal to the formula). Rigorous tail after degree 5: choose `rho' = 3 < rho` (the ellipse `E_3` reaches `x = 5/3 < 2`), `M = max |f| on E_3 = 1/(2 - 5/3) = 3`, so `sum_(k>5) |a_k| <= 2 M rho'**(-5)/(rho' - 1) = 0.01235`; the true tail is `a_6/(1 - 1/rho) = 5.84e-4`, so the bound holds and is conservative; stamp `Certified`. **Modular identity**: `E_4**2 = E_8` (weight 8, Sturm bound `floor(8/12) + 1 = 1` coefficient) is decided by `a_0 = 1`; the first 12 coefficients (`1, 480, 61920, 1050240, 7926240, 37500480, ...`) agree, stamp `Certificate`.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16037` (region cap) |
| Stage B match | `O(region)` PHF probes + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16031`, `SstMatchError` |
| Stage C region | `O(region)` + `O(s)` solve/residue calls (`s` = singular candidates) | region arrays | per request | `E16032`, `E16034` |
| Jets (Stage D) | sum `O(N)`, product / exp / log / power `O(N**2)`, composition `O(N**(5/2))`, reversion `O(N**3)` | jet arena (hash-consed programs) | per level | `E16037` (`order_max`) |
| Ladders X / Y / Z | `O(ladder_budget)` rung applications; Z at most 13 tests | memo DAG | tasks per request, speculative races | `E16031`, `E16037`, `E16038` |
| Stage E verify | `K` coefficient re-derivations or `n_points` evaluations, or one exact identity | stamp record | per result | `E16033` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16036` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `series` / `summation` | Maxima `taylor` / `nusum` / `sum` | Mathematica `Series` / `Sum` / `SumConvergence` | mpmath `nsum`, Arb / FLINT | **Vetra SST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Expansion with order | `O(x**n)` term, heuristics | `taylor` with order | `SeriesData` with order | Taylor models (Arb) | **jets with exact order accounting (7.3), relative-precision rule, `NeedMore` loop** |
| Radius / region | not reported in general | not reported | via `SeriesCoefficient`, `Limit` | n/a | **`SrsRegion` with `exact` flag, annuli, half-planes, sectors, boundary status (7.2, 8.2)** |
| Convergence decision | partial (`is_convergent`) | none | `SumConvergence` (tests by cases) | none | **ladder Z with recorded `Inconclusive`, never decided by sampling (7.9)** |
| Closed-form summation | Gosper, hypergeometric, heuristics | `nusum` (Gosper), `sum` | Gosper/Zeilberger internally | `nsum` numeric | **explicit decision boundary S1-S8, certificates (7.10)** |
| Formal vs convergent | not distinguished | not distinguished | `SeriesData` is formal | n/a | **`SeriesStatus`; formal results carry no convergence claim (7.14)** |
| Summability / acceleration | none | none | `NSum` with methods | `shanks`, `richardson`, `nsum` extrapolation | **regular methods + Tauberian bridge, acceleration only for convergent verdicts (7.11)** |
| Remainder bounds | none | none | none | Arb rigorous | **`SrsRemainder` with `rigorous` only when thresholds are proved (7.15)** |
| Compile-time planning / caching | none | none | none | none | **phase 5.8, query-cached, EBR plans** |
| Peer engines (limits, residues, integrals, PF, transforms) | partly internal | partly internal | partly internal | none | **typed async hand-offs (10)** |

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion (the node still reaches rungs X1-X2 by hash).
2. **Non-regular constraints** (equal operands, `g(0) = 0`, hypergeometric ratio, `f'(0) != 0`, `p = q + 1`) are checked in *verify*, not encoded as back-references.
3. **A truncated series always travels with its order**; `drop_order()` is explicit and recorded (8.3).
4. **A formal series never carries a convergence claim**; evaluation at `z != 0` is `E16035`.
5. **Numeric partial sums never decide convergence** (Z13); a Raabe sample above 1 is not `R > 1`.
6. **`Inconclusive` is not `Divergent`**; only a proved `Diverges` earns `ProvenDivergent`.
7. **A conditionally convergent series is never reordered, split by linearity or multiplied** without Mertens.
8. **Acceleration of a divergent sequence returns a summability value** (Aitken on `2**(n+1) - 1` gives `-1`), never a sum.
9. **Radius from coefficients alone is a cross-check, not a result**; `exact` needs a singularity or a proved limit.
10. **Boundary points are unknown until tested**; `ln(1 + x)` converges at `1`, diverges at `-1`.
11. **Gosper "no" means no hypergeometric antidifference**, not "no closed form" (`H_n`).
12. **Asymptotic sectors end at Stokes rays**; no silent extension, no termwise differentiation without a certificate.
13. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
14. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.
15. **Removable singularities** do not limit the radius (`sin(z)/z`), non-removable ones always do.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog coefficient round trip** | for every `tay` row (210) with concrete constants, the jet of the series text equals the jet of the left-hand expression computed by the derivative GST (exact rationals) to the order stated; failures block the Series Tree build |
| **Catalog coverage** | every flat-matchable row (502) and structural rule (358) has a generated test expression that resolves to that leaf; every name-shaped row (467) resolves through `name-*` or the binding table |
| **Regions** | for each of the 303 annotated rows the planner's own singularity analysis reproduces the stated radius / region (exact), including boundary rows (`<=`) |
| **Order rules** | randomized jets: the stated truncation order of every operation of 7.3 is sharp (the next coefficient differs) and never optimistic, against a high-order reference |
| **Convergence ladder** | each test of Z1-Z12 decides its catalog example; `--verify-tests` never produces a contradiction; Raabe/ratio/root at `L = 1` return `Inconclusive`; the 82 `conv` rows reproduce their stated verdicts |
| **Closed forms** | Gosper certificates verified in rationals; `H_n`, `sum 1/k` return "no hypergeometric antidifference"; Zeilberger recurrences are checked against brute-force sums for `n <= 20`; the `named` rows (200) are reproduced by Y1-Y8 where a rung applies |
| **Formal / asymptotic** | `sum n! x**n` is `Formal`; evaluation at `x != 0` raises `E16035`; Stieltjes bounds hold on `E_1`, Stokes-ray requests raise `E16034`; acceleration of divergent sequences yields `Summable` |
| **Summability** | each regular method reproduces the ordinary sum on convergent series; Frobenius consistency (`(C,1)` implies Abel); no Tauberian upgrade without the coefficient condition |
| **Termwise guards** | termwise differentiation/integration refused without the guard; Fourier series of a discontinuous function: Gibbs flag, no uniform claim; Cauchy-product counterexample rejected |
| **Operator series** | Neumann/exp/log series match the matrix engine's closed forms; spectral-radius guard blocks divergent series; BCH/Magnus guards enforced |
| **Hand-offs** | each peer request/reply round trip is deterministic; the IST and LST views of `SeriesRequest` reproduce the sibling documents' examples; a missed deadline skips an optional rung and raises `E16038` for a mandatory one; a peer SHA change invalidates exactly the dependent plans |
| **Numeric ladder** | N1-N6 enclosures contain high-precision references on the benchmark set; `rigorous = 1` only where thresholds are proved |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly |
| **Async ordering** | results independent of task completion order; speculative rung races resolve by the fixed rule of 12.6; summation kernels bit-identical across lane counts |
| **Incrementality** | editing one function invalidates only its SST/summary/plan/code (and callers on signature change); a rule patch invalidates only dependents |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Rule catalog and container: [`series.md`](./series.md), [`series-tree-container.md`](./series-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md); finished engines used as models: [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md)
- Peer catalogs: [`sequences.md`](../sequences/sequences.md), [`partial-fractions.md`](../partial-fractions/partial-fractions.md), [`functional-approx.md`](../functional-approx/functional-approx.md), [`residues.md`](../../calculus/residues/residues.md), [`limits.md`](../../calculus/limits/limits.md), [`integrals.md`](../../calculus/integral/integrals.md), [`fourier-transforms.md`](../../transforms/fourier/fourier-transforms.md), [`laplace-transforms.md`](../../transforms/laplacian/laplace-transforms.md), [`z-transforms.md`](../../transforms/z-tranform/z-transforms.md), [`mellin-transforms.md`](../../transforms/mellin-transform/mellin-transforms.md), [`hankel-transforms.md`](../../transforms/hankel-transform/hankel-transforms.md)
- Peer shadow-tree engines: see the table of section 10 (all written; sequences interface: [`sequences-shadow-tree-engine.md`](../sequences/sequences-shadow-tree-engine.md) 10.4)

## 18.6 Open items

1. **Request spelling** (`series`, `$series`, `$sum`, `$prod`, `sum_(...)`) and the attribute spelling `@ser_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16031..E16038`, the **opcode range** `0xA0..0xAF` and the **phase number 5.8** have no registry entry and may collide with sibling engines proposed in parallel.
3. **Permanent id map** (`series-id-map.md`, `series-regex*.csv`) is specified (6.8) but not generated.
4. **Class heuristic**: the `tay/named/conv/...` split of 5.4 is textual; the 27 `General` rows are assigned by keyword and the flat/name split (502/467) is a spelling heuristic.
5. **Sequences-engine interface** (resolved): `SeqLimitRequest`, `SeqLimitReply` and `SeqInfoRequest` are adopted unchanged by [sequences 10.4](../sequences/sequences-shadow-tree-engine.md); the sequences engine adds `SeqInfoReply` and serves acceleration through `SeqAccelRequest`. Remaining: the wire spelling is **PENDING CONVENTION** like every request type.
6. **Decision scope**: Gosper/Zeilberger/Petkovsek are specified as the decided boundary for hypergeometric sums; whether to add the holonomic (D-finite) closure properties for products and compositions of P-recursive sequences beyond the catalog is a scope decision. Algebraic-function singularity analysis beyond the Newton polygon (Darboux/transfer asymptotics of coefficients) is only a residue-engine hand-off.
7. **Budgets and spot-check parameters** (`order_max`, `ladder_budget`, `K`, `n_points`, `fft_threshold`) are design targets to be tuned by the benchmark plan.
8. **Multivariate series** carry a log-convex polyradius family only as a design; coefficient extraction for more than two variables is not specified beyond Lagrange-Good.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `series.md`, 1525 lines, SHA-256 `27aad09c1836c56451291517061a54e5f41768da0d24f1c7f3f5fadb3a0ff122` (equal to the container's coverage proof, recomputed) |
| Container | `series-tree-container.md`, SHA-256 `61c6b3423e1e4b891c4c418864881968f274bba74b6d6270bf65c2636e8812ba` |
| Catalog leaves | 1327 (969 rows + 358 rules), 23 chapters in 13 parts |
| Rule classes (section 5.4) | rcore 18, rconv 52, ralg 16, rhyp 17, rfour 66, rlaur 21, rdir 19, rasym 21, rsumm 32, rmat 38, rstoch 58 (sum 358) |
| Row classes (section 5.4) | tay 210, alg 44, conv 82, named 200, hyp 60, qser 54, four 35, orth 67, laur 46, dir 43, asym 31, summ 28, mat 27, stoch 17, mlnum 25 (sum 969) |
| Row shapes | flat-matchable 502, name/description-shaped 467 (sum 969); rows with a region/radius annotation in the result text 303; rows annotated entire 72 |
| Key32 | FNV-1a of the whitespace-free expression text reproduces the container's keys for all 1327 leaves (0 mismatches); 1305 distinct keys, 21 keys shared by 43 leaves |
| `RegexSet` capacity check | 502 flat-matchable leaves vs `max_set_patterns` 4096 -> 1 shard; 467 name-shaped leaves use `name-*` patterns only; 358 rules dispatched structurally |
| Permanent-id plan | 23 blocks `0x00..0x16` (one per chapter), 233 blocks free (`0x17..0xFF`) |
| Parser | `regen.parse` helper (read-only import); classification script in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3 (`fractions`, `decimal`, `math`); results quoted in sections 7 and 17 |

The class split is a **heuristic text classification**, not a semantic proof; it exists to make the automatic-vs-bound split explicit and reproducible. Regenerate this record whenever `series.md` or its container changes (their SHA-256 values are embedded above).
