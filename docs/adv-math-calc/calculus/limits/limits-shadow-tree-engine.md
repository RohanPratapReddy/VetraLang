# LIMIT SHADOW TREE (`LST`) — AST-ALIGNED LIMIT-EVALUATION TRAVERSAL, TENDENCY INFERENCE, REGEX-DRIVEN RULE MATCHING, TECHNIQUE-LADDER PLANNING & ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Limit Shadow Tree (LST)**. It is the limit analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md), "GST") and the sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md), "IST"). It is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`LstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a limit can be requested, **infers a tendency class for every node** (what the sub-expression does as the limit variable approaches its point), **matches** each node against the **Limit Tree** rule catalog ([`limit-tree-container.md`](./limit-tree-container.md), which indexes all 1652 entries of [`limits.md`](./limits.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a technique ladder (direct substitution, table, algebra, squeeze, growth comparison, guarded L'Hopital, series hand-off, asymptotic scales, side analysis, exp-log reduction, sequences/Cesaro/Stolz, multivariable path/polar/epsilon, complex, limits of integrals and sums, numeric extrapolation) and produces **limit plans** whose every result carries a **value kind** (finite, `+inf`, `-inf`, `DNE`, oscillating, `Undetermined`), a **side**, **validity conditions** and a **verification stamp**.
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing the frozen catalog tree of `limit-tree-container.md` (1652 leaf rows, section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (`math` only: direct evaluation, Richardson, polar sampling, Simpson); **nothing in this specification was compiled or run**.
- **NOTE**: The classification columns of section 5.4 (`std`, `dne`, `worked`, ...) are a **heuristic text classification** of catalog entries, not a semantic proof (same status as the `class` column of the GST and IST). Soundness never rests on them: every finite value, every infinity and every `DNE` carries an independent certificate (section 8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 1984 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `c85053f403d6...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::advmath` calculus and `$std::math`. Somewhere a **limit** is requested: a function at a finite point (two-sided or one-sided), at `+-inf`, the limit of a **sequence**, a **multivariable** or **complex** limit, the limit of an **integral, sum or product** with a parameter, a **distributional** or **probabilistic** limit (`limit(f, x, a)`, `limit(f, x, a, side)`, `lim(f, n, inf)`; **PENDING CONVENTION**: the request spelling `$limit` / `limit(...)` is not yet in the convention documents; the LST treats the calls `limit`, `lim`, `limsup`, `liminf`, `$eval("lim_(x->a) ...")` and the catalog's own `lim_(x->a)` text as the request heads, see section 6.7). Evaluating that dynamically (a general-purpose limit routine at every call) repeats symbolic work, and, worse, a *numeric guess* is routinely mistaken for a limit (catastrophic cancellation near the point, slowly converging scales such as `ln(x)**3 / sqrt(x)`, oscillation, path dependence). A **compile-time shadow tree** does the tendency inference and technique search *once per function*, caches the verified result and lets every later call execute a precomputed plan: a closed-form value with its conditions, or an extrapolation program flagged as *numeric*.

The defining difference from differentiation and integration: **a limit may not exist, and "does not exist" has several distinct meanings** (different one-sided values, unbounded oscillation, path dependence, divergence to an unsigned infinity). Neither differentiation nor integration has a *negative* result that is itself a theorem. The LST therefore plans *decisions* (which technique, which hand-off, closed form versus extrapolation) and carries **certificates for negative answers**: a `DNE` is only reported with a witness pair (two sides, two paths, two subsequences) or a divergence proof, never as the fall-through of a failed search (`Undetermined` is the honest fall-through).

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong limit, never a guess as exact** | every result is stamped by an independent check (extended-precision sampling, series remainder, epsilon-delta certificate, witness pair) before publish; a number from the numeric ladder is always flagged `Numeric` and never exact (8.4, 7.18) |
| 2 | **Honest about the boundary** | `LimValueKind` separates `DNE`, `Oscillating`, `Divergent`, `Undetermined`; `Undetermined` is never reported as `DNE` (8.5) |
| 3 | **Fast** | tendency inference by `O(1)` class algebra first (most limits are determinate); exact `O(1)` perfect-hash table lookup second; regex only for fusion/family/text patterns; ladder ordered by cost (6, 7, 9) |
| 4 | **Low compute** | hash-consed CSE of expressions, memoized limit DAG, shared sub-limits across call sites, closed form preferred to sampling (9) |
| 5 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 6 | **Exhaustive** | every limit-requesting construct class in 5.1 is handled; every one of the 33 catalog chapters is bound in 5.4 |
| 7 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16011..E16018`; termination guard on every rewrite loop, notably L'Hopital (7.7) |
| 8 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic sample points and seeds, no completion-order dependence (12.6) |

## 1.3 Where the LST sits

New compile phase **5.7 "Limit Shadow"** (**PENDING CONVENTION**: phase number proposed; the GST occupies 5.5, the IST 5.6) between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, shapes and constants known) and runs again after monomorphization for generic functions (one LST per instantiation). It **needs the derivative GST** (L'Hopital works on derivative plans) and the **series engine** (Taylor/Laurent/asymptotic expansions), and is **needed by** the IST (improper-integral endpoints, Frullani, asymptotic order for convergence tests), the series/sequence engines (convergence of terms, radius of convergence) and the residue engine (order of a pole by limit): the engines reference each other's summaries, never each other's internals.

| # | Phase (compilation-engine section 1.4) | LST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | provides node types, constants, `$const` values, parameter ranges, `$param` signs |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields read inside a limit expression) |
| 5.5 | Gradient Shadow (GST) | peer: derivative plans for L'Hopital, differentiation of limits with respect to a `$param` |
| 5.6 | Integral Shadow (IST) | peer: limit of an integral hands the integrand to the IST for closed forms; the IST asks the LST for endpoint limits |
| **5.7** | **Limit Shadow (this spec)** | **build LST, infer tendencies, match rules, side analysis, ladder plan, verify** |
| 6 | Decorator/macro expansion, monomorphization | re-key LST per instantiation |
| 7 | VIR construction | consumes the plan: emits `lim.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on emitted closed forms and extrapolation kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `LIM_*` ops and extrapolation kernels (12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    LST["Limit Shadow Tree<br/>(SoA, same ids)"]
    LT["Limit Tree<br/>(rule catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Technique ladder<br/>(plan + cost model)"]
    PEERS["Peer engines<br/>deriv GST / series / sequences / integral / residues / PF / func-approx"]
    PLAN["LimPlan<br/>(value + side + conditions + stamp, or extrapolation program)"]
    VIR["VIR lim.* / Tier-1..3 JIT"]

    SRC --> AST --> LST
    LT <--> LST
    RX <--> LST
    LST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "LST" adds on top of existing pieces

| Existing piece | What it already provides | What the LST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel limit-oriented annotation tree (request kind, point, side, tendency class per node) |
| Limit Tree (`limit-tree-container.md`) | rule lookup by head/shape, rule programs, `LimitEmitter` / `GruntzAsymptotic` (its sections 6-12) | the **traversal that asks the right question for every node**, tendency algebra, the technique ladder, composition, side/condition tracking, certificates, cross-engine hand-offs |
| Derivative GST | derivative plans | L'Hopital steps on a plan instead of on text; `d/d(param)` of a limit by uniform-convergence-checked interchange |
| Series engine | Taylor/Laurent/asymptotic expansions | request/reply contract with order tracking and certified remainder (10.2) |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **limit-pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **LST** | Limit Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *limit-region* node |
| **Request** | A node asking for a limit: kind (function, one-sided, at infinity, sequence, multivariable, complex, of integral/sum/product, distributional, stochastic), variable(s), point(s), side, parameters, wish (`Symbolic`, `Value`, `Both`), tolerance |
| **Limit region** | The sub-DAG below a request: all nodes that depend on a limit variable. Only region nodes get an `LstNodeHot` record |
| **Tendency class** | What a node does as the variable approaches the point: tends to `0` (from above/below/either), to `1`, to a finite nonzero value, to `+inf`, `-inf`, unsigned `inf`, is bounded and oscillating, or unknown. It is the class symbol of a node in the flat grammar (6.3) and the heart of the engine |
| **Indeterminate form** | A node whose operator applied to its children's tendency classes is not decided by the algebra of limits: `0/0`, `inf/inf`, `0*inf`, `inf-inf`, `1**inf`, `0**0`, `inf**0` (8.1). Marked on the node; selects the rungs |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a tendency placeholder) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `(1 + a/x)**(b*x)`, `f(x)/f(x)`, a Frullani quotient) as one catalog leaf or rule instance |
| **Technique ladder** | Fixed cost-ordered list of limit techniques (7.1); each rung either returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`LimPlan`)** | Execution-ready description: closed-form value program or extrapolation program, side, conditions, stamp |
| **Conditions (`LstCond`)** | The validity side-conditions travelling with a result: parameter guards (`a > 0`), interchange hypotheses (dominating function exists, uniform convergence), non-vanishing denominators, branch choice |
| **Stamp (`LstStamp`)** | Verification evidence: `Tabulated`, `Sampled`, `SeriesProved`, `EpsilonCertified`, `WitnessPair`, `Extrapolated`, `Unverified` (8.4) |
| **Comparability class** | Equivalence under `lim log|f| / log|g|` finite nonzero (Gruntz); orders the Hardy-field scales `log < power < exp` (7.6) |
| **Summary (`FunctionLimSummary`)** | Interprocedural abstraction of a function used inside a limit expression or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `LST` annotation arrays, (2) `FunctionLimSummary`, (3) one `LimPlan` per request, (4) emitted code (VIR / bytecode / extrapolation kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: LstReqKind : u8 {
    None = 0, Function = 1, OneSided = 2, AtInfinity = 3, Sequence = 4, Multivariable = 5, Complex = 6,
    OfIntegral = 7, OfSum = 8, OfProduct = 9, Parametric = 10,      # Parametric: limit with a $param held symbolic (result is a function of it)
    Limsup = 11, Liminf = 12, Distributional = 13, Stochastic = 14, Topological = 15   # last three: Mode results, section 7.17
}

$enum: LstSide : u8 { Both = 0, Right = 1, Left = 2, Radial = 3, Path = 4, Complex = 5 }   # Radial: along a ray (Abel, directional); Path: user-given curve; Complex: direction-free on the Riemann sphere

$enum: LstPoint : u8 { Finite = 0, PlusInf = 1, MinusInf = 2, ComplexInf = 3, Origin = 4, Vector = 5, Sequence = 6 }

$enum: LimValueKind : u8 {
    Finite = 0, PlusInf = 1, MinusInf = 2, UnsignedInf = 3,        # UnsignedInf: |f| -> inf with no consistent sign (complex pole)
    DNE = 4,                  # proved not to exist (witness or divergence proof attached)
    Oscillating = 5,          # bounded, cluster set an interval or set (limsup/liminf attached)
    Undetermined = 6,         # no rung decided; never reported as DNE
    Mode = 7                  # distributional / stochastic / topological result: symbolic mode of convergence, not a number
}

$enum: LstNodeKind : u8 {
    Constant   = 0,   # no dependence on any limit variable: tends to itself
    Dependent  = 1,   # depends on a limit variable
    Parameter  = 2,   # depends on a $param field or a held-symbolic parameter, not on the variable
    PiecewiseL = 3,   # abs, sign, max, min, floor, ternary, piecewise: split by side / breakpoints first
    Discrete   = 4,   # integer index n: sequence variable, never a continuous variable
    Distribution = 5, # delta, Heaviside, kernel: Mode result only
    Opaque     = 6    # foreign / unknown callee without summary: needs @lim_rule or numeric fallback
}

$enum: Tend : u8 {                 # tendency class of a node (also the placeholder alphabet of the flat grammar, 6.3)
    Unknown = 0, Const = 1, ZeroBoth = 2, ZeroPlus = 3, ZeroMinus = 4, One = 5, FiniteNonzero = 6,
    PlusInf = 7, MinusInf = 8, UnsignedInf = 9, Bounded = 10,       # Bounded: bounded, oscillating (sin(1/x)), no limit claimed
    Indeterminate = 11, Discrete = 12, PathDep = 13                  # PathDep: multivariable, direction-dependent
}

$enum: IndetForm : u8 { None = 0, ZeroOverZero = 1, InfOverInf = 2, ZeroTimesInf = 3, InfMinusInf = 4, OnePowInf = 5, ZeroPowZero = 6, InfPowZero = 7 }

$enum: LstMatchSource : u8 {
    None = 0, PhfExact = 1, RegexFusion = 2, RegexText = 3, NamedClass = 4, Structural = 5, UserRule = 6,
    Handoff = 7,          # result came from a peer engine (series, integral, residue, sequences, PF)
    Numeric = 8           # extrapolation program, flagged
}

$enum: LstTechnique : u8 {                       # ladder rungs, section 7.1; value = rung - 1
    Direct = 0, Table = 1, Algebraic = 2, Squeeze = 3, Growth = 4, LHopital = 5, Series = 6, Asymptotic = 7, OneSided = 8,
    AtInfinity = 9, ExpLog = 10, Sequence = 11, Multivariable = 12, Complex = 13, OfIntegral = 14, Mode = 15, Numeric = 16, None = 255
}

$enum: LstStampKind : u8 { Unverified = 0, Tabulated = 1, Sampled = 2, SeriesProved = 3, EpsilonCertified = 4, WitnessPair = 5, Extrapolated = 6, ProvenNone = 7 }
$enum: LstWish : u8 { Symbolic = 0, Value = 1, Both = 2 }

$enum: LstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, SideSensitive = 16, Removable = 32, FromText = 64,
    Monotone = 128, Even = 256, Odd = 512, Periodic = 1024, PositiveNear = 2048, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: LstNodeHot {
    u32 rule;            # Limit Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / tendency placeholder id)
    u8  node_kind;       # LstNodeKind
    u8  match_source;    # LstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # LstFlag bitset
    u8  tend;            # Tend, the inferred tendency class of this node at the request point
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: LstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 inner_node;      # inner function g(x) recorded by a fusion transition (substitution, exp-log)
    u32 form_node;       # for an indeterminate node: node holding the rewritten (resolved) form
    u16 indet_form;      # IndetForm
    u16 guard_note;      # DomainGuard id from the Limit Tree, if any
    str note;            # human-readable match/ladder trace (--emit=lim-trace only)
}

$struct: LstCond {       # validity conditions carried with a result: all must hold for the value to be valid
    $arr[u32] param_guard_nodes;    # AST nodes of parameter guards (a > 0, Re s > 0, k integer)
    u8  interchange;                # 0 none needed, 1 DCT proved, 2 MCT proved, 3 uniform convergence proved, 4 UNPROVED (result refused)
    u8  nonvanishing;               # 1: a denominator was shown nonzero on a punctured neighbourhood
    u8  branch;                     # 0 none, 1 principal branch assumed (ln, sqrt, asin of complex argument), 2 branch fixed by side
    u8  integer_param;              # 1: result valid for integer parameter only
}

$struct: LstStamp {
    u8  kind;            # LstStampKind
    u8  n_points;        # sample points used (0 unless Sampled / Extrapolated)
    u8  rigorous;        # 1 only for SeriesProved / EpsilonCertified / WitnessPair / enclosing Taylor models; 0 for sampling and extrapolation
    f64 max_rel_err;     # worst observed relative deviation of the stamp check
    u32 peer_plan;       # peer-engine plan handle used by the stamp (series / derivative), 0 = none
    u64 seed;            # deterministic seed (node id, plan hash) for sample points and path search
}

$struct: LimStep {       # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;     # status: 0 applied, 1 reduced, 2 handoff, 3 passed
    u32 child_request;   # request id of the reduced sub-limit (or 0)
}

$struct: LimWitness {    # evidence for DNE / Oscillating / PathDep
    u8  kind;            # 0 two sides differ, 1 two paths differ, 2 two subsequences differ, 3 divergence bound, 4 unbounded oscillation, 5 iterated limits differ
    f64 value_a; f64 value_b;       # the two (different) limits, NaN when a side diverges
    u32 witness_a; u32 witness_b;   # AST/expression handles of the two paths or subsequences
}

$struct: LimResult {
    u32 value_expr;                 # handle of the value expression (finite / inf), 0xFFFFFFFF when none
    u8  value_kind;                 # LimValueKind
    u8  side;                       # LstSide the result is valid for
    $arr[u8] side_values_kind;      # for Both: kinds of the Left and Right results when they differ (DNE witnesses)
    LstCond cond;
    LstStamp stamp;
    LimWitness witness;             # filled when value_kind is DNE / Oscillating
    f64 numeric; f64 err_lo; f64 err_hi;   # numeric estimate with enclosing interval (NaN when symbolic only)
    u8  err_is_rigorous;            # 1 only for proved enclosures, else 0
    u8  order;                      # series order that was needed (Taylor/Laurent order tracking), 0 if none
    $arr[LimStep] trail;            # technique trail (deterministic order)
}

$struct: LimPlan {
    u64 plan_hash;                  # content hash of (def, request, wish, tol, rules_sha, O-level)
    u8  req_kind;                   # LstReqKind
    u32 n_results;
    $arr[LimResult] results;        # post-order; the last one answers the request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: FunctionLimSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  tend_at_inf;                # if the function is used inside a limit expression: Tend of f(x) as x -> +inf (cached asymptotic class), Unknown if not computed
    i16 growth_order;               # Hardy-field level: -1 log-like, 0 power-like, +1 exp-like, 100 unknown
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST: all LST arrays are *parallel arrays over region-dense indices*. The build step assigns each limit-region node a dense index (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region), so memory scales with the sum of limit-expression sizes, not with the AST. `LstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `LimResult` records are sparse (one per request plus one per reduced sub-request).

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; assign `node_kind` relative to each request's variable set; `height`; hash-cons id | per function | LST skeleton, `ExprDag` view |
| B | **Tendency + Match** | Bottom-up per height level: infer `tend` of each node by the algebra of limits (8.1); flag indeterminate forms; then Limit Tree PHF -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `tend`, `rule`, `class_sym`, `match_source`, `IndetForm` |
| C | **Side & Region** | One-sided split where signs matter, breakpoints of `abs`/`floor`/piecewise, removable-singularity detection, domain of the punctured neighbourhood, symmetry flags (`Even`/`Odd`/`Periodic`), monotonicity hints | per request (interval arithmetic) | split sub-requests, `LstFlag`s, `LstCond` skeleton |
| D | **Plan** | Technique ladder with cost model and budgets (7, 9); reduced sub-requests; hand-offs | per request (tasks) | `LimPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): independent sampling in extended precision, series remainder, epsilon-delta certificate, witness pair | per result | stamped `LimResult`s |
| F | **Emit** | Instantiate rule programs through `LimitEmitter` / `GruntzAsymptotic` into VIR / bytecode / extrapolation kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` result unless `LstConfig.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache. A `Numeric` result is **never** `Finite` with `rigorous = 0` and `stamp.kind != Extrapolated`: the type system of `LimResult` (8.4) forbids reporting an extrapolated number as exact.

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
            if is_request(n): open_request(n)     # records vars, points, side, params, wish, tol; marks its expression sub-DAG as region
```

- **No recursion** (deep generated expressions cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`. Equal sub-expressions get one id: the basis for CSE (9.3), for the memoized limit DAG (`LimitMemoCache`, container section 10) and for the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the catalog's key32, which is FNV-1a of the whitespace-free text of the catalog expression): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `cbrt(y) -> y**(1/3)`, `log_b(y) -> ln(y)/ln(b)`, `a**x -> exp(x*ln(a))` for constant `a`, `sec/csc/cot/sech/csch/coth -> reciprocal`, `x -> +inf` and `x -> inf` identified, associative-commutative operands sorted by hash-cons id. Catalog and program pass through the same canonicalizer. The limit header (`lim_(x->0+)`) is part of the key: the point and the side are *not* canonicalized away, so `lim_(x->0+) 1/x` and `lim_(x->0-) 1/x` (leaves 21, 22) are different keys.
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `x#k`, so a limit variable bound by a request is a fresh *bound* variable and cannot be captured by an outer `x`.
- **Variable sets**: a request names its limit variables `V = {x}` (or `{x, y, ...}` for `Multivariable`, `{n}` for `Sequence`). A node is `Dependent` if it depends on a member of `V`; `Parameter` if it depends only on other symbols that vary (a `$param` field, a held-symbolic parameter); `Constant` otherwise. Recomputed per request.

## 4.3 Statements and assignments

| Source form | LST handling |
| :--- | :--- |
| `y <- limit(f, x, a);`, `y = ...;`, `e -> y;`, chained `a <- b <- e;` | one definition `y#k := request`; the plan result is bound to `y#k`; later uses of `y#k` inside another limit are `Constant` |
| `(a, b) <-- (limit(f, x, 0), limit(g, x, inf))`, `-->` | arity-checked parallel definitions; the two requests are independent tasks and share CSE |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `s += limit(...)`, `++ / --` | desugared to `s#k+1 := s#k op request`; `++`/`--` are `Discrete` |
| `+++` cumulative sum | `Discrete` path: partial sums are a sequence; `limit(partial_sums, n, inf)` is an `OfSum` request, not a cumulative limit |
| assignment into a place (`a[i] <- limit(...)`) | the request is hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time (value or certified interval) when its inputs are constants; the value is folded only when `value_kind = Finite` or a signed infinity and the stamp is rigorous or `Tabulated` |

## 4.4 Control flow

| Construct | LST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside a limit expression** | `PiecewiseL`: the planner finds the breakpoints (where the predicate changes) by solving the predicate boundary (solve-engine hand-off when not linear). If the point is a breakpoint, the request is **split into a Left and a Right sub-request** (one arm each); otherwise only the arm containing the neighbourhood is kept. `Both` exists iff the two values are equal (one-sided criterion, leaf 6) |
| `$if` **around** a request | the request is planned once per branch; both plans are cached; the runtime picks one |
| `$switch` / `$match` on the expression | arm-wise split as for `$if`; arms with unreachable guards are dropped |
| `$loop`, `$for`, `$while`, for-each containing a request | **loop-invariant expression** (hash-cons id independent of the loop variable and loop-carried state): hoisted and planned once; **loop-variant with the loop variable as a parameter**: planned once as a `Parametric` request `L(t)` (closed form in `t` if one exists, else a per-iteration kernel); loop-carried: per-iteration extrapolation only |
| a `$loop` / `$while` **that is itself the limit** (an iteration `x_(k+1) = g(x_k)` run to convergence) | recognized as a `Sequence` request on the recurrence; fixed-point and rate analysis by rung 12 (7.13); never executed to "see where it goes" at plan time |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan |
| `$yld` generators | a request inside a generator is planned once; each resume re-evaluates with new parameters |
| `$try / $catch / $finally`, `$defer` | `LimError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time (the plan stores the error) unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; a limit inside a stage is planned with the stage's own LST; no limit crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot depends on a limit variable:
1. *Intrinsic / library function* with a catalog leaf (`sin`, `erf`, `Gamma`, `zeta`, ...) -> matched by section 6 (`PhfExact` or `NamedClass`); its **tendency table** (value at the point, behaviour at `+-inf`, sign, growth level) is a static record of the binding table (6.7).
2. *User function* `limit(f, x, a)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget`, else summarized (`FunctionLimSummary`): a body with control flow becomes a `PiecewiseL` expression, a body with loops/mutation/foreign calls becomes `Opaque`.
3. *Recursive function (SCC)* -> never limited symbolically (no finite expression): `Sequence` request on the recurrence if it has the form `x_(k+1) = g(x_k)`, else `Numeric` flagged; summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@lim_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the numeric ladder (7.18) flagged `Numeric`, else error `E16011`.

**Classes (`$cls`).** `$param[...]` fields (and `$pbuf`, `$preg`, ...) read by a limit expression are **`Parameter`** nodes: a request whose expression depends on them is planned as a `Parametric` request, so the class summary records `d result / d field` availability (differentiation of a limit: the derivative GST differentiates the closed form; the interchange `d/da lim = lim d/da` needs uniform convergence on a parameter neighbourhood, carried as `LstCond.interchange`, otherwise the derivative request is refused with `E16014`). Each `$mtd` gets its own LST/summary keyed by `(impl, method, instantiation)`. A `ClassLimSummary` unions the requests of all methods. Virtual dispatch uses the concrete summary when devirtualized; otherwise the call site uses the conservative union of the overriding methods' `depends_on_param` and plans each override separately. Non-parametric fields are `Constant`. Constructors (`ClassNew`) initialize fields as constants; reads afterwards are `Parameter`.

## 4.6 Equations and implicit constructs

| Construct | LST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Difference quotient `(f(x+h) - f(x))/h` as `h -> 0` | recognized as the derivative definition; routed to the derivative GST (`DerivRequest`), the LST only certifies the existence conditions (differentiability, one-sided agreement) | P01.C02 (leaf 17 and neighbours), P06.C02 Frechet row |
| Riemann sum `(1/n) * sum f(k/n)` | `OfSum` request rewritten to `integral(0..1) f` (rung 15), integrand handed to the IST | P07.C02 |
| Residue by limit `lim (z - z0)**m f(z)` | the residue engine asks the LST for the pole order (smallest `m` with a finite nonzero limit) | P06.C04 |
| Fixed-point iteration, power iteration, gradient flow | `Sequence` request on the recurrence; contraction factor via the derivative GST (`|g'(x*)| < 1` certificate) | P11.C02 |
| Improper-integral endpoint `lim F(b-)` | issued by the IST (10.3 there); answered with side, signed infinity or `DNE` | P04.C08 |
| `limsup`, `liminf`, `lim` of a sequence of sets | `Limsup/Liminf` requests: the cluster-set interval; non-numeric (set/topological) limits are `Mode` results (7.17) | P09 |
| Stochastic limits `X_n -> X` | `Mode` result: the mode (a.s., in probability, in `L**p`, in distribution) and the implication lattice; never confused with pointwise limits | P10 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the LST | `node_kind` | Tendency / rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | tends to itself | `Constant` | `Const`, `Zero*`, `One`, `FiniteNonzero` by value |
| identifier equal to the limit variable | the variable `V` | `Dependent` | tends to the point (`Const`, `PlusInf`, `ZeroPlus` for `x -> 0+`, ...) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | `Const` |
| `a + b`, `a - b`, `-a` | algebra of limits; `inf - inf` is indeterminate | `Dependent` | 8.1 table; leaves 2 (sum law), 11 (`inf - inf`) |
| `a * b`, `a / b` | algebra of limits; `0*inf`, `0/0`, `inf/inf` indeterminate; quotient law needs a nonzero limit | `Dependent` | leaves 3, 4, 10, 8 |
| `a ** b` | power rule, exponential-indeterminate forms `1**inf`, `0**0`, `inf**0` | `Dependent` | leaf 9 |
| `a // b`, `a % b`, bit/shift/compare/logical | `Discrete` unless inside a predicate | `Discrete` | none |
| `x as T`, `abs`, `sign`, `max`, `min`, `floor`, `ceil`, `round`, ternary, `$match` | piecewise; one-sided split at breakpoints | `PiecewiseL` | section 4.4, 7.10 |
| `f(args)`, `obj.m(args)` | library function or user callee | by callee | 4.5, section 6 |
| `x \|> f \|> g` | composition law: continuity of the outer function at the inner limit (leaf 5), else inner tendency feeds the outer's table | `Dependent` | leaf 5 |
| `limit(...)`, `lim(...)`, `$eval("lim_ ...")`, catalog `lim_(...)` text | **a request** | request | 6.6, 6.7 |
| `sum(...)`, `prod(...)`, `a[i]` over an index | `OfSum` / `OfProduct` requests when the bound is the limit variable; partial-sum sequences | `Discrete` / `Dependent` | P07.C02, P04.C06 |
| `integral(...)` with a limit variable in bounds or integrand | `OfIntegral` request (rung 15) | `Dependent` | P07, P04.C08 |
| `A @ B`, `$einsum`, `$eigval`, `$diagconv` | matrix-valued: entrywise limit, or operator-norm convergence; spectral limits by rung 17 | `Dependent` (matrix-valued) | P11 |
| `(a, b, c)` tuple, `(x, y) -> (0, 0)` | vector point: `Multivariable` request | `Dependent` | P06 |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the LST adds no statement kinds, it only recognizes **where a request sits** and what it depends on. `$jump` regions are not hoisted (the request stays in place, planned independently).

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.7) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Custom activation/loss expressions given as strings | regex lexer path; asymptotic class of the named activation from the binding table (6.7) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the LST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |
| A sequence given by a recurrence or generator | `Sequence` request on the recurrence (4.4) |

## 5.4 Catalog binding: every chapter of `limits.md` / the Limit Tree

*Computed*: classification of the 1652 catalog leaves by the form of their text (heuristic, priority order `rule`, `dne`, `infv`, chapter family, `std`):

- `rule` = rule lines (499): theorems, laws, definitions, failure cases, techniques. Invoked structurally by the ladder; each states conditions the engine must *check*, not assume.
- `dne` = row whose result text starts with `DNE` (43): proved-not-to-exist rows, with the witness text (`left -1, right +1`, `oscillates in [-1, 1]`, ...). They feed the witness templates of 8.5.
- `infv` = row whose result starts with a signed or unsigned infinity (58).
- `std` = remaining rows of the standard tables with a finite value (578), reached by `PhfExact` or fusion.
- `worked` = rows of P05.C02 with an indeterminate-form tag and a worked reduction (71): `0/0` 17, `inf - inf` 13, `inf/inf` 11, `inf**0` 9, `1**inf` 9, `0*inf` 8, `0**0` 3, other 1 (sum 71). These rows are the **fusion families** of 6.4.
- `multi` / `complex` = P06.C02 / P06.C04 rows (29 / 49): path, polar, iterated, Riemann-sphere limits.
- `intsum` = limits of integrals, sums and products (P07.C02, P04.C08): 91.
- `delta`, `topo`, `prob` = nascent-delta families (30), topological/categorical (40), probabilistic (54): **Mode** results, reached by name, not by shape.
- `numml` = numerics and machine-learning limits (110): iteration orders, step-size, scaling limits.

Further *computed* facts about the 1153 rows: **1054** are `lim`-shaped (flat-matchable by expression), **99** are name/statement-shaped (nascent kernels, convergence modes, categorical limits: reached through `name-*` patterns); **396** rows have the point at `+-inf`; **138** are sequence limits (`n`, `k`, `m -> inf`); **109** have a one-sided point (`0+`, `a-`, ...); **144** carry a validity guard in the result text (`(a > 0)`, `(Re s > 0)`, `(k integer)`). The 499 rules plus 1054 `lim`-shaped rows plus 99 name-shaped rows = 1652. **Duplicate keys** (*computed*): 1640 distinct key32 values over 1652 leaves; 12 keys occur twice (the same expression catalogued in two chapters, e.g. `lim_(x->0) (e**x - 1 - x) / x**2` at leaves 28 and 393, key `b19dbae6`): the PHF bucket holds both ordinals, the lower ordinal wins, and the build test asserts that the two result texts agree (18.4).

`std + dne + infv + worked + multi + complex + intsum` rows are reachable by **automatic matching**; `rule` leaves through the **structural dispatcher** (6.1 step 5) and the intrinsic binding table (6.7); `delta + topo + prob + numml` by `lookup_name`.

| branch | chapter | leaves | rule | std | dne | infv | worked | multi | complex | intsum | delta | topo | prob | numml | how the LST reaches them |
|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|:---|
| P01.C01 | Core Limit Laws & Indeterminate Rules | 14 | 14 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | laws and reductions: `Structural`; algebra of limits (8.1), rungs 3, 6, 11 |
| P01.C02 | Limits Table | 46 | 0 | 42 | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | rung 2 table lookup, `PhfExact` (7.3) |
| P02.C01 | Advanced Limit Theorems | 8 | 8 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | advanced theorems: DCT/MCT/Fatou rung 15, path/polar rung 13, distributional rung 16 |
| P02.C02 | Advanced Limits Table | 12 | 0 | 11 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | table lookup (7.3); multivariable/stochastic rows routed by head |
| P03.C01 | Epsilon-Delta, Epsilon-N, and Epsilon-M Variants | 31 | 31 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | definitions: epsilon certificates (8.5), `Structural` |
| P03.C02 | Limit Laws and Their Failure Cases | 29 | 29 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | limit laws and failure cases: algebra of limits (8.1) |
| P03.C03 | Failure Cases of Limit Laws and Standard Counterexamples | 28 | 0 | 14 | 11 | 3 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | counterexamples: guard rows that make a rung refuse (7.7, 8.2) |
| P03.C04 | Continuity, Uniform Continuity, Squeeze, Monotone Limits, and Mean-Value Links | 36 | 36 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | continuity rung 1, squeeze rung 4, monotone rung 12 |
| P03.C05 | L'Hopital, Taylor, Asymptotic, and Hierarchy Rules | 44 | 44 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | L'Hopital, Taylor, Gruntz, hierarchy: rungs 5-8 (7.6-7.9) |
| P04.C01 | Standard Limits (Algebraic, Rational, and Radical) | 59 | 0 | 55 | 0 | 4 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | table + rung 3 algebra (factor, rationalise) |
| P04.C02 | Standard Limits (Roots, Powers, and Factorials of n) | 81 | 0 | 71 | 2 | 8 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | table + rung 12 sequences + rung 8 Stirling scale |
| P04.C03 | Standard Limits (Exponential and Logarithm, All Bases) | 108 | 0 | 103 | 0 | 5 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | table + rung 11 exp-log + rung 5 growth |
| P04.C04 | Standard Limits (Trigonometric and Inverse Trigonometric) | 96 | 0 | 90 | 2 | 4 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | table + rung 7 series + rung 4 squeeze |
| P04.C05 | Standard Limits (Hyperbolic, Inverse Hyperbolic, and Growth Hierarchy) | 64 | 0 | 50 | 0 | 14 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | table + rung 5 growth hierarchy |
| P04.C06 | Standard Limits (Stirling, Harmonic, Gamma_E, Wallis, and Product Forms) | 68 | 0 | 67 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | rungs 8, 12, 15: Stirling, harmonic, Wallis, products |
| P04.C07 | Standard Limits (Gamma, Beta, Zeta, Error Function, Bessel, Airy, Lambert W, Elliptic) | 88 | 0 | 75 | 4 | 9 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | table + rung 8 asymptotic scales (special functions) |
| P04.C08 | Dirichlet, Fresnel, Frullani, and Oscillatory-Integral Limits | 27 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 27 | 0 | 0 | 0 | 0 | rung 15 oscillatory integrals + integral-engine hand-off |
| P05.C01 | Indeterminate Forms and Determinate Forms | 15 | 15 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | determinate/indeterminate forms: tendency algebra (8.1) |
| P05.C02 | Indeterminate Forms with Worked Reductions | 71 | 0 | 0 | 0 | 0 | 71 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | worked reductions: fusion families (6.4) + rungs 3, 5-7, 11 |
| P06.C01 | Multivariable Limit Theory | 16 | 16 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | multivariable theory: rung 13 (7.14) |
| P06.C02 | Multivariable Limits Table | 41 | 0 | 0 | 11 | 1 | 0 | 29 | 0 | 0 | 0 | 0 | 0 | 0 | multivariable table: path tests, polar, epsilon (7.14) |
| P06.C03 | Complex Limit Theory | 27 | 27 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | complex theory: rung 14 (7.15) |
| P06.C04 | Complex Limits Table | 59 | 0 | 0 | 9 | 1 | 0 | 0 | 49 | 0 | 0 | 0 | 0 | 0 | complex table: rung 14, series/residue hand-off (10.2, 10.4) |
| P07.C01 | Interchange, Asymptotic, and Summability Theorems | 51 | 51 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | interchange theorems: DCT/MCT conditions (7.16, 8.2) |
| P07.C02 | Limits of Integrals and Sums Table | 64 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 64 | 0 | 0 | 0 | 0 | integral/sum/product limits: rung 15, Cesaro rung 12 |
| P08.C01 | Distributional Convergence Rules | 24 | 24 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | distributional rules: rung 16 (7.17) |
| P08.C02 | Nascent Delta Families Table | 30 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 30 | 0 | 0 | 0 | nascent delta families: name/shape lookup, rung 16 |
| P09.C01 | Topological and Categorical Limit Rules | 63 | 63 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | topological/categorical rules: rung 16, symbolic only |
| P09.C02 | Topological and Categorical Limits Table | 41 | 0 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 0 | 40 | 0 | 0 | topological/categorical table: name lookup, symbolic result |
| P10.C01 | Convergence Modes and Limit Theorems | 69 | 69 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | convergence modes and theorems: rung 16, `Mode` results |
| P10.C02 | Probabilistic Limits Table | 54 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 54 | 0 | probabilistic table: name lookup, `Mode` results |
| P11.C01 | Numerical and Machine-Learning Limit Rules | 72 | 72 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | numerical/ML rules: extrapolation rung 17, orders rung 12 |
| P11.C02 | Numerics and Machine-Learning Limits Table | 116 | 0 | 0 | 1 | 5 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 110 | numerics/ML table: iteration and scaling limits, rungs 12, 17 |
| **total** | 33 chapters in 11 parts | **1652** | **499** | **578** | **43** | **58** | **71** | **29** | **49** | **91** | **30** | **40** | **54** | **110** | |

The `rule` leaves of each chapter carry the *conditions* of the theorem; the 12-class split above is for routing and reporting only.

---

# 6. THE MATCHING ENGINE (LIMIT TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete`; or all children are determinate and the operator is decided by the algebra of limits (8.1) | `O(1)` | `tend` assigned, no rule needed (this is **rung 1, direct substitution / continuity**, performed at Stage B) |
| 2 | **Limit Tree PHF** on canonical key32 (container section 7.1), then canonical-hash verification (constants `a, b, c, n, p, q` bound as *parameters* of the leaf, not compared by value) | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | Node is **indeterminate** or its head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (equality marker, exponent/sign guard, form tag) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference or nascent-kernel/mode name -> `lookup_name` (the `delta`, `topo`, `prob` rows, named activations) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum/product/quotient/composition laws, squeeze, L'Hopital, exp-log, one-sided, Cesaro/Stolz, DCT/MCT, path test) | `O(1)` | `Structural` |
| 6 | `@lim_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (Taylor-friendly -> series; integral/sum/product -> integral or sequences engine; pole order -> residue) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.18) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16011` |

Most nodes finish at step 1: **limits of elementary expressions are mostly determinate**, so the regex engine and the ladder run only for indeterminate nodes and for nodes whose head can root a fusion/family/text pattern. Cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol** (here a **tendency class**), and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`1**inf` forms, `f/f`, Frullani quotients) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**; *non-regular* conditions specific to limits (a parameter sign `b > 0` that fixes `+inf` versus `-inf`, integrality of an exponent, `g' != 0` near the point for L'Hopital, `F(0)`/`F(inf)` existence for Frullani) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the LST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "lim:" point-kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := tendency | fusion-state | leaf-class
tendency    := "V"        # the limit variable itself (tends to the point)
             | "C"        # constant w.r.t. the variable set (any value)   | "C0" "C1" "C2" "Chalf" "Cm1"   # value-specialized constants
             | "Z"        # tends to 0 (either side or unsigned)  | "Zp" | "Zm"   # tends to 0 from above / from below
             | "J"        # tends to 1
             | "Y"        # tends to a finite nonzero value, not 1
             | "P"        # tends to +inf    | "M"  # tends to -inf    | "I"  # |.| -> inf, sign not fixed
             | "O"        # bounded, oscillating (sin(1/x)), no limit claimed
             | "L"        # affine in V: a*V + b with a a nonzero constant
             | "R"        # rational function of V
             | "H"        # exp/log tower member (Hardy-field element): comparability analysis applies
             | "G"        # non-affine inner-function candidate g(V) for substitution / composition
             | "W"        # parameter-dependent constant (a $param field, a held-symbolic parameter)
             | "U"        # unclassified (unknown tendency)
             | "D"        # Discrete (index n, integer)
             | "X"        # direction-dependent (multivariable): result differs along paths
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fi00, Fe1inf)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (n = Limit Tree leaf)
```

**Tendency algebra is encoded in the matcher.** Each operator has a transition table over tendency classes (8.1), compiled into the same `RegexSet` as short anchored patterns, e.g. `^add/2 (Z|Zp|Zm) (Z|Zp|Zm)$ -> Z`, `^div/2 C P$ -> Zp-or-Zm (sign by C)`, `^pow/2 J P$ -> Fe1inf (indeterminate)`. Sign-carrying classes (`Zp`/`Zm`, `P`/`M`) are what let `1/x` at `0+` become `P` and at `0-` become `M` without a separate pass.

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression (point) | Flat lines (bottom-up) |
| :--- | :--- |
| `sin(x) / x` (`x -> 0`) | `call:sin/1 V` -> `Z`; `div/2 Z V` -> **`Fi00`** (indeterminate `0/0`); fusion row `lim_(x->0) sin(x)/x` -> **`K(sin x / x)`** (table leaf) |
| `(1 + a/x)**(b*x)` (`x -> inf`) | `div/2 C P` -> `Z`; `add/2 C1 Z` -> `J`; `mul/2 C P` -> `P` (guard `b > 0`); `pow/2 J P` -> **`Fe1inf`**, fusion row leaf 25 (`e**(a*b)`) |
| `cos(x)**(1/x**2)` (`x -> 0`) | `call:cos/1 V` -> `J`; `pow/2 V C2` -> `Zp`; `div/2 C1 Zp` -> `P`; `pow/2 J P` -> **`Fe1inf`**; no table leaf -> exp-log rung (7.12) |
| `x * sin(1/x)` (`x -> 0`) | `div/2 C1 V` -> `I`; `call:sin/1 I` -> `O`; `mul/2 V O` -> `Z * O` -> **squeeze fusion** (`Z` times `O` with bounded witness) -> leaf `x*sin(1/x)` |
| `abs(x) / x` (`x -> 0`) | `call:abs/1 V` -> `Zp`; `div/2 Zp V` -> **`Fi00`** with `PiecewiseL` flag; side split (7.10): right `1`, left `-1` -> `DNE` witness |
| `x - x` | `sub/2 V =` -> **`Z`** (equality marker, exactly `0` on the common domain) |
| `sin(x) / sin(x)` | `div/2 Fsin =` -> **`J`** (equality marker, on the punctured neighbourhood where `sin(x) != 0`) |
| `sqrt(x**2 + a*x + b) - x` (`x -> +inf`) | `add/2 ...` -> `P`; `call:sqrt/1 P` -> `P`; `sub/2 P V` -> **`Fiinf-inf`**, fusion row leaf 18 (`a/2`) |
| `x**2 / (x**2 + y**2)` (`(x,y) -> (0,0)`) | `div/2 Z Z` -> **`Fi00`** with two variables -> multivariable rung (7.14): path family `y = m*x` -> `X` |

The tendency lattice used by verify is `Z < Zp, Zm`, `J < Y`, `P, M < I`, `O` and `X` separate, `U` above all (a `U` node can later be refined, never the reverse).

## 6.4 Compiling the rule automaton (`LstRuleAutomaton`)

At build time the Limit Tree catalog (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[PMI]`); `U` accepts any class.
- **Pattern generation from catalog text**: catalog expressions use the symbols `a, b, c, n, p, q, s, m` for constants and `x`/`n`/`h` for the limit variable; the generator tokenizes the expression, maps constants to `C`, the variable to `V`, `k*x` / `a*x + b` to `L`, infers the tendency of every sub-node *at the catalog point* by the 8.1 tables, and moves each parenthesized side condition (`(a > 0)`, `(p > 0)`, `(Re s > 0)`, `(k integer)`) into a **`DomainGuard`** attached to the leaf; the guard is not part of the regex. The **point and side** are part of the leaf header and select the shard.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `lim x**p ln x` at `0+` with guard `p > 0` loses to the fully numeric `lim x ln x`, which loses to the equality fusion.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, the **sign guard** (`b > 0` makes `b*x` tend to `+inf`; `b < 0` makes it `-inf`), the integrality of exponents, the **non-vanishing of the denominator near the point** (needed by the quotient law and by `f/f -> 1`), the **L'Hopital hypotheses** (`g' != 0` near the point, derivative plans exist), and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 1054 `lim`-shaped leaves (flat-matchable) against `RegexLimits.max_set_patterns = 4096` -> `ceil(1054 / 4096) = 1` shard, partitioned (if the limit is lowered) by point kind (finite / one-sided / `+-inf` / sequence / multivariable / complex); the hot set holds only the indeterminate-form and fusion-trigger transitions (target: tens to low hundreds of patterns). The 99 name-shaped leaves have name patterns in the `name-*` shard; the 499 rules are dispatched structurally.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the Limit Tree SHA-256 (`394f94d2...` container, `c85053f4...` catalog, section 19).

### Built-in fusion families (each target is a catalog leaf or rule)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / rule (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Direct (continuity) | any operator with determinate children | `Composition (Continuity) Law` (leaf 5), sum/product/quotient laws (2-4) | outer function continuous at the inner limit; quotient: denominator limit `!= 0` |
| `0/0` | `div(Z, Z)` | table rows, L'Hopital (leaf 8), Taylor (leaf 12), factor/rationalise | form tag + `g != 0` on punctured nbhd |
| `inf/inf` | `div([PMI], [PMI])` | rational dominance (leaf 13), growth hierarchy, L'Hopital | comparability classes (7.6) |
| `0*inf` | `mul(Z, [PMI])` | `Zero-Times-Infinity Reduction` (leaf 10) -> `0/0` or `inf/inf` | which factor to invert: the one with simpler derivative (9.2) |
| `inf-inf` | `sub(P, P)`, `add(P, M)` | `Infinity-Minus-Infinity Reduction` (leaf 11): common denominator / conjugate | rationalise first, then `0/0` rungs |
| Exp-log | `pow(J, [PMI])`, `pow(Z, Z)`, `pow([PMI], Z)` | `Exponential-Log Indeterminate Reduction` (leaf 9) | `f > 0` near the point (log defined) |
| Linear-inner | `call:F(L)` | table leaf `F` with factor (`sin(a*x)/(b*x) -> a/b`) | `a, b != 0` literal |
| Rational dominance | `div(R, R)` at `+-inf` | leaf 13 (`m < n`: 0, `m = n`: `a_m/b_n`, `m > n`: `+-inf`) | degrees and leading signs (sign for `-inf`: `(-1)**(m-n)`) |
| Radical at infinity | `sub(call:sqrt(Q), L)` | rows 18-19 (`a/2`, `-a/2`) | conjugate; sign of `x` at `+inf` vs `-inf` (since `sqrt(x**2) = |x|`) |
| Bounded times null | `mul(Z, O)` | Squeeze leaf 7 (`x*sin(1/x) -> 0`) | witness bound `|O| <= B` |
| Equality | `div(U, =)`, `sub(U, =)` | `f/f -> 1`, `f - f -> 0` | punctured-neighbourhood nonvanishing |
| Frullani-type limit | `div(sub(call:F(mul(C,V)), call:F(mul(C,V))), V)` | Frullani rows (P04.C08) | `F(0)`, `F(inf)` exist; hand to the integral engine |
| Riemann sum | `mul(div(C1, D), sum(...))` | `OfSum -> integral(0..1)` | mesh -> 0, integrand Riemann integrable |
| Path family | `div(Z, Z)` in two variables | multivariable rows (P06.C02) | rung 13 |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. The tendency of level `h+1` needs the tendencies of level `h`, which is exactly the wavefront. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The LST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|->|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= lim|limsup|liminf|integral|sum|prod|inf|DNE
```

The head grammar of a limit request in text is `lim_(var->point[+|-]) expr`, `lim_((x,y)->(a,b)) expr`, `lim_(n->inf) sum_(k=1..n) expr`, `limsup_(n->inf) expr`; `->` is the point arrow, `..` the catalog's bound separator, `inf` a keyword only after the arrow or inside bounds, and a trailing `+`/`-` on the point is the **side marker** (`0+`, `pi/2-`) lexed as a separate `OP` token directly before `)`. The Pratt parser produces a request node with `LstSide`. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16016`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`LstBindingTable`)

A static table mapping **request heads, library functions, activation names and descriptive-entry names** to Limit Tree leaves and **tendency records**:

| Family | Bound intrinsics / modules | Record |
| :--- | :--- | :--- |
| Request heads | `limit`, `lim`, `limsup`, `liminf`, `lim_inf`, `lim_sup`, `$eval("lim_...")` | request kind, point, side |
| Elementary functions | `exp`, `ln`, `sqrt`, `sin`, `cos`, `tan`, `atan`, `sinh`, `cosh`, `tanh`, `abs`, `floor` | value at finite points, behaviour at `+-inf` and at poles, sign near zeros, **growth level** (`ln`: -1, power: 0, `exp`: +1), continuity domain |
| Special functions | `Gamma`, `zeta`, `erf`, `Bessel`, `Airy`, `W`, elliptic `K`/`E` | asymptotic leading term at `+-inf` and at poles (P04.C07 rows), Stirling scale for `Gamma`/`factorial` |
| Activations / losses | `relu`, `sigmoid`, `softmax(T)`, `gelu`, ... | saturation limits, temperature limits (P11.C02) |
| Discrete operators | `factorial`, `binom`, `fib`, `prime_pi`, `H` (harmonic) | asymptotic equivalents (`n! ~ sqrt(2*pi*n)*(n/e)**n`, leaf 247; `p_n ~ n ln n`; `H_n ~ ln n + gamma_E`) |
| Convergence-mode and kernel names | `delta`, `Poisson kernel`, `Fejer kernel`, `a.s.`, `in probability`, `weak*`, `pullback`, `ultralimit` | `Mode` leaves of P08-P10 |
| Peer requests | `taylor`, `series`, `integral`, `residue`, `partial_fraction` | hand-off request builders (10) |

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../grad/derivatives-regex.md), [`derivatives-id-map.md`](../grad/derivatives-id-map.md)): `limits-regex.csv`, `limits-regex-sets.csv`, `limits-id-map.md`. **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** `limits.md` has no id column, so the LST allocates ids by the word layout `word32 = bank << 16 | pid` with `bank = 0x0002` for the core catalog (the derivative engine owns `0x0000`; bank table in [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md) 3.2) and `pid = block << 8 | slot`, where **`block` = global chapter index** (the 33 chapters, in catalog order, take blocks `0x00..0x20`) and `slot` = position of the leaf in its chapter, appended **never reused**. The largest chapter (P04.C03, 108 leaves) fits in one 256-slot block, leaving blocks `0x21..0xFF` (223 blocks) for later additions. A pattern is bound to its permanent id, not to the leaf ordinal, so catalog edits renumber ordinals without invalidating cached plans.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `tend-*` | flat line of one AST node (6.3) with children tendencies | tendency class | Stage B tendency algebra |
| `flat-*` | flat line of one AST node | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7), `delta`/`topo`/`prob`/`numml` leaves |

---

# 7. THE TECHNIQUE LADDER

## 7.1 Order, rung contract and early exit

A request that is not satisfied by direct substitution or an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified value or a classified non-existence), **Reduced** (a new, strictly simpler sub-request; the rung's identity is recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable".

| # | Rung (`LstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 1 | `Direct` — tendency algebra, continuity (7.2) | all child tendencies determinate | no |
| 2 | `Table` — perfect-hash / regex flat match (7.3) | expression matches a leaf at this point and side | no |
| 3 | `Algebraic` — factor, cancel, rationalise, conjugate, common denominator, `0*inf`/`inf-inf` rewriting (7.4) | form tag `0/0`, `inf-inf`, `0*inf`, radicals, rational | yes |
| 4 | `Squeeze` — comparison, monotone bounds (7.5) | bounded-times-null, trig/oscillating factor, explicit bounds | yes |
| 5 | `Growth` — Hardy-field comparability, Gruntz MRV (7.6) | `inf/inf`, towers of `exp`/`ln`/powers | yes |
| 6 | `LHopital` — guarded differentiation of numerator and denominator (7.7) | `0/0`, `inf/inf`, derivative plans cheaper than the expression | yes |
| 7 | `Series` — Taylor/Laurent/asymptotic hand-off with order tracking (7.8) | analytic at the point, cancellations in the leading terms | yes |
| 8 | `Asymptotic` — Stirling, Laplace/Watson, special-function scales (7.9) | `n!`, `Gamma`, integrals with a large parameter | yes |
| 9 | `OneSided` — side split, sign and branch analysis (7.10) | `PiecewiseL`, odd poles, `abs`, `floor`, branch cuts | **no: runs as soon as any node is `SideSensitive`** |
| 10 | `AtInfinity` — substitution `t = 1/x`, rational dominance (7.11) | point is `+-inf` and a finite-point rung is cheaper | yes |
| 11 | `ExpLog` — `f**g -> exp(g ln f)` (7.12) | `1**inf`, `0**0`, `inf**0` | no |
| 12 | `Sequence` — function/sequence transfer, Stolz-Cesaro, monotone (7.13) | request is over integer `n` | yes |
| 13 | `Multivariable` — path tests, polar, epsilon-delta (7.14) | vector point | no |
| 14 | `Complex` — Riemann sphere, pole/essential-singularity classification (7.15) | complex point | yes |
| 15 | `OfIntegral` — DCT/MCT/Fatou, Riemann sums, Laplace's method, integral-engine hand-off (7.16) | limit of an integral/sum/product | yes |
| 16 | `Mode` — nascent kernels, convergence modes, topological limits (7.17) | distributional/probabilistic/categorical | no |
| 17 | `Numeric` — extrapolation ladder with certified-interval flagging (7.18) | all above `Pass`, or cost model says cheaper | no (last) |

Rung 9 is not an optional technique but a **precondition**: Stage C splits a side-sensitive request into `Left` and `Right` sub-requests *before* the rest of the ladder runs, so every other rung sees a one-sided or side-insensitive problem. Rung 1 is already done at Stage B for free; it appears in the table so the trail records it.

For `LstWish::Value` on a request whose closed form is known to be expensive (large series order, deep tower) the cost model may run rung 17 first and then **verify** the extrapolated number against the symbolic candidate when it arrives. For `LstWish::Symbolic` the ladder stops with `Undetermined` plus the best classification (leading-term estimate) and never silently substitutes a number (`E16011` if nothing applies).

**Reduction measure.** Every `Reduced` step must lower a well-founded measure `mu(request) = (tower_height, order_to_vanish, degree_sum, node_count)` in lexicographic order, **or** be a recognized cyclic form that is cut by the guard of 7.7. A rung that cannot show a decrease returns `Pass`. This is the *global termination guard*; with it the ladder runs at most `ladder_budget` rung applications (target default 256 per request) before `E16017`.

## 7.2 Direct substitution and continuity (rung 1)

The first act on every request: substitute the point and read the **tendency** of the root. If the root class is determinate (not `Indeterminate`), the limit is the class value: `Const` -> that constant, `P`/`M` -> signed infinity, `Z` -> `0`. Conditions that make "plug in the value" **sound** and that the engine checks rather than assumes:

- **Continuity at the point**: every function on the path is continuous *at* the point (table of the binding table), or the point is an interior point of the domain. Composition law (leaf 5) is applied only when the outer function is continuous at the inner limit; `sign(g(x))` and `floor` are not, and route to rung 9.
- **Quotient law** (leaf 4): only if the denominator's tendency is nonzero finite, or the numerator is finite nonzero and the denominator is `Zp`/`Zm` (-> signed infinity by the sign rule) or `Z` with unknown sign (-> `UnsignedInf` only if one-sided analysis has not been requested; otherwise rung 9 splits first).
- **Sum/product laws** (leaves 2-3) need *both* limits finite; any infinite operand consults the 8.1 table, and indeterminate combinations leave rung 1 with a form tag.
- **Domain**: the point must be a limit point of the domain of the expression, and the punctured neighbourhood must lie inside it (`sqrt(x)` at `0` is one-sided; `ln(x)` at `0` is `0+` only). Violation is handled by restricting the side, never by extending the function.

## 7.3 Table lookup (rung 2)

Exact PHF probe on the canonical key (point and side included), then regex fusion for the parametric rows. The bound *constants* of the row become parameters of the result expression (`lim_(x->inf) (1 + a/x)**(b*x) -> e**(a*b)`). A `DomainGuard` that cannot be shown from the `$param` range makes the match **conditional**: the result is returned with the guard recorded in `LstCond.param_guard_nodes` (`strict` mode: `E16014`). A table hit is stamped `Tabulated` and, in addition, spot-sampled by rung-independent sampling (8.4) whenever `LstConfig.stamp_tabulated = 1` (default for debug builds).

## 7.4 Algebraic simplification (rung 3)

Rewrites that leave the limit unchanged and remove the indeterminacy, applied under the measure of 7.1:

| Rewrite | Trigger | Soundness condition |
| :--- | :--- | :--- |
| Factor and cancel a common vanishing factor | `0/0` rational: `(x**n - a**n)/(x - a) -> n a**(n-1)` (leaf 16) | cancellation is valid on the punctured neighbourhood (the point itself is excluded by the limit) |
| Rationalise / conjugate | `inf - inf` with radicals, `0/0` with radicals | `(sqrt(A) - B)(sqrt(A) + B) = A - B**2`; sign of `sqrt(A) + B` fixed near the point (else a sign case split) |
| Combine fractions | `inf - inf` of two quotients | common denominator nonvanishing on the punctured neighbourhood |
| Divide by the dominant term | `inf/inf` | the dominant term is determined by comparability (7.6), not by guess |
| `0*inf` -> quotient | `mul(Z, [PMI])` | invert the factor whose derivative/series is simpler (9.2); result form `0/0` or `inf/inf` |
| Polynomial division, Horner at infinity | `R` at `+-inf` | degrees, leading coefficients (rational dominance, leaf 13) |
| Trigonometric/hyperbolic identities | `0/0` with trig | half-angle, `1 - cos x = 2 sin**2(x/2)`; identities valid on the whole neighbourhood |
| Cancel a common factor with an **equality marker** | `div(U, =)` | factor nonzero on the punctured neighbourhood; else the limit of the quotient is **not** `1` and the rewrite is refused |

Every rewrite is checked by **hash-cons equality of the two expressions on random points** (the rewrite is an identity) before the limit of the rewritten form is accepted; a failed identity check discards the rewrite and records `E16013` in the trail (the ladder continues).

## 7.5 Squeeze theorem and comparison (rung 4)

Applies when an expression is a product of a null factor and a bounded factor, or lies between two simpler expressions (leaf 7). The planner looks for bounds from the **bound table** of the binding table (`|sin| <= 1`, `|cos| <= 1`, `0 <= sin**2 <= 1`, `|atan| <= pi/2`, `{x} in [0,1)`, `0 <= e**(-x) <= 1` for `x >= 0`), builds `g <= f <= h`, and requires `lim g = lim h` by recursive requests (each stamped). Conditions: the inequality holds on a *punctured neighbourhood* of the point (checked by interval arithmetic on a dyadic family of subintervals of the neighbourhood, then by derivative-GST monotonicity where the bound is not tabulated); both bounds have a limit and they agree. **Monotone limits** (leaf of P03.C04): a monotone bounded function/sequence converges; the value is then obtained by a bounding sequence or by the other rungs, not by monotonicity alone. Squeeze never concludes `DNE`: failure of the bounds is `Pass`.

## 7.6 Growth comparison, Hardy-field ordering and Gruntz (rung 5)

For `inf/inf` and for any expression built from `exp`, `ln`, powers and constants, the LST orders the functions in the **Hardy-field scale**: for functions at `+inf`, `ln**a(x) << x**b << exp(x**c)` with strict dominance between levels and `exp(ln(x)) = x` collapsing levels. The table of 7.1 records the *growth level* in the `FunctionLimSummary.growth_order`. Procedure (the container's `GruntzAsymptotic`, leaves 235-237):

1. Collect the exp/log subexpressions and compute the **comparability classes**: `f ~ g` iff `lim log|f| / log|g|` is finite nonzero. This is itself a limit (of lower tower height), so the recursion terminates by the measure of 7.1 (tower height decreases).
2. The **most rapidly varying set** (`mrv`) is the set of members of maximal class. If `x` itself is in the mrv set the expression is first rewritten with `x = exp(y)` (level raise).
3. Pick one representative `w` (`w -> 0+`), rewrite all mrv members as `c * w**e` with constants `c, e`.
4. Expand the expression as a power series in `w` whose coefficients come from lower classes (recursively); the **leading term** decides: exponent of `w` (`>0` -> `0`, `=0` -> coefficient limit, `<0` -> signed infinity by the coefficient sign).

Conditions: all subexpressions lie in the Hardy field (no `sin(x)` at infinity, no `floor`); an oscillating factor makes the request `Pass` to rung 4 (squeeze) or `Oscillating`. The standard consequences are available as table rows without recursion: `(ln x)**p / x**q -> 0` (`q > 0`), `x**p / e**(q*x) -> 0` (`q > 0`), `c**n << n! << n**n` (leaf 247). A worked growth check: `x**5 / e**x` at `x = 50` equals `6.03e-14` and at `x = 200` equals `4.4e-76`, while `(ln x)**3 / sqrt(x)` at `x = 1e30` is only `3.3e-10`: the slowly-vanishing case is exactly why the engine proves the limit by comparability and does not read it off samples.

## 7.7 L'Hopital's rule with termination guard (rung 6)

The rule (leaves 204-207, 8) is applied to `f/g` of form `0/0` or `inf/inf` by obtaining **derivative plans** from the derivative GST (10.1): `DerivRequest(f, x)` and `DerivRequest(g, x)` with `want = plan` so the derivative is a precomputed program with its own hash-cons id.

**Hypotheses checked before every application** (they are the failure rows of P03.C03/C05, each is a refusal rule):

1. `f, g` differentiable on a punctured (one-sided) neighbourhood; `g' != 0` there (leaf 210: with `g' = 0` infinitely often the rule is silent about `f/g`).
2. The form really is `0/0` or `inf/inf` (leaf 211: `(1+x)/x` at `0` is not `0/0` and formal differentiation gives the wrong value).
3. The derivative quotient has a limit (finite or signed infinite). **If it does not, nothing is concluded** (leaf 208: `x**2 sin(1/x) / x -> 0` although `f'/g' = 2x sin(1/x) - cos(1/x)` has no limit): the rung returns `Pass`, not `DNE`.

**Termination guard** (the global measure plus three structural detectors; any trip ends the rung with `Pass` and a trail note, error `E16015` only in `strict` mode):

- **Cycle detector**: the hash-cons id of the new quotient `f'/g'` is compared with a ring buffer of the previous quotients **and with their reciprocals**. `sinh/cosh` -> `cosh/sinh` -> `sinh/cosh` (leaf 209) trips immediately; the engine then falls back to rung 3/5 (divide by `e**x`, giving `(1 - e**(-2x))/(1 + e**(-2x)) -> 1`).
- **Growth detector**: the node count of `f'` or `g'` exceeds `lh_growth_factor` times the original (target default 4) or the derivative tower height grows: expression swell beats the rule; hand off to rung 7 (series) or rung 5.
- **Depth cap**: `lh_depth` applications (target default 6); `0/0` rows needing more than the cap are series-friendly, and rung 7 is cheaper.

L'Hopital is *never* the first technique when a table row, a conjugate, or a growth comparison applies; the cost model (9.2) places it after them, and prefers rung 7 whenever the first non-vanishing order is `>= lh_series_switch` (target 3) because the series handles all orders at once. The two-sided and one-sided versions (leaf 207) are applied per side after rung 9. The Stolz-Cesaro analogue for sequences (leaf 214) is rung 12.

## 7.8 Series expansion hand-off (rung 7)

For `0/0` (and the rewritten `0*inf`, `inf-inf` forms) with analytic pieces, the leading-term method (leaf 12) is delegated to the series engine ([`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md)) with an **order-tracking contract** (10.2): the LST asks for the expansion of numerator and denominator at the point *to order `m`*, starting at the smallest `m` that could suffice (`m = order_to_vanish` of the lowest-order known term) and increasing by one up to `series_order_max` (target default 8) until the **first non-vanishing coefficient** of both appears. The reply carries the expansion, the remainder bound and the analyticity radius; the limit is the ratio of leading coefficients with exponent difference deciding `0`, finite, or `+-inf`. Laurent expansions handle poles (`0*inf` after inversion); asymptotic expansions (Puiseux, with `ln`) handle `+-inf` and non-analytic points. Order tracking is recorded in `LimResult.order` and is what the container's `Taylor / Little-o` rule needs to state its validity (the *used order* beyond which the remainder is `o(x**m)`). A reply whose **remainder bound is rigorous** upgrades the stamp to `SeriesProved` (rigorous = 1); a formal series without bound is `Sampled`-grade. Example: `(tan x - sin x)/x**3` needs order 3 (`x**3/2` leading): the numerator expansion `x + x**3/3 - x + x**3/6 = x**3/2`, limit `1/2` (leaf, P01.C02).

## 7.9 Stirling, asymptotic scales and special-function limits (rung 8)

For integer-index factorial-type expressions the planner substitutes the **asymptotic equivalent with its error term**: `n! = sqrt(2*pi*n)*(n/e)**n * (1 + 1/(12*n) + 1/(288*n**2) + ...)` (leaf 247 plus the Stirling rows of P04.C06), `Gamma(z) ~ sqrt(2*pi/z)*(z/e)**z`, `H_n = ln n + gamma_E + 1/(2n) + ...`, `p_n ~ n ln n`, `binom(2n, n) ~ 4**n / sqrt(pi*n)`. A limit of a ratio of such expressions reduces to rung 5 on the exponential/power parts and to constants on the algebraic parts. Laplace's method and Watson's lemma (P07.C01 rules; hand-off to the integral engine for the integrand reduction) give `integral(0..inf) x**M e**(-x) dx = Gamma(M+1) ~ sqrt(2*pi*M)*(M/e)**M` (leaf 1175). **Condition**: the equivalence `a_n ~ b_n` (ratio -> 1) transfers limits of *ratios and products* but **not** of differences or of exponents (`(1+1/n)**n` with `n` replaced by an equivalent changes the limit): the planner applies `~` only inside multiplicative contexts and carries the next term when a difference/exponent context needs it. Numeric check of the scale: `n! / (sqrt(2*pi*n)*(n/e)**n)` is `1.000833678` at `n = 100`, against `1 + 1/1200 = 1.000833333` and with the next term `1.000833681` (section 17.6).

## 7.10 One-sided limits, sign and branch analysis (rung 9)

Stage C makes a request `SideSensitive` if any node on a path from the point is one of: `abs`, `sign`, `floor`/`ceil`/`round`, `max`/`min`, a ternary/piecewise, an odd-order pole (`1/x`), `sqrt`/`ln`/`asin`/`acos`/`pow` with a non-integer exponent near its domain boundary, or an inverse trig/hyperbolic function near a branch point. Then:

1. **Split** into `Left` (`a-`) and `Right` (`a+`) sub-requests; each is planned independently (this is also the unit of caching).
2. **Sign analysis** per side (interval arithmetic, or the derivative GST for the sign of a derivative): a quotient `C/Zp` -> `P` if `C > 0` else `M`; `C/Zm` the opposite; this is how `1/x` at `0+` -> `+inf` and at `0-` -> `-inf` (leaves 21-22) fall out.
3. **Branch**: for `ln`, `sqrt`, `asin`, `acos`, `**` with a non-integer exponent and complex arguments, the principal branch is assumed and **recorded** (`LstCond.branch = 1`); approaching a cut from two sides yields different limits and is handled as a two-sided request (`atan` at `+-inf`: `pi/2` and `-pi/2`, leaves in P01.C02).
4. **Reunion** by the one-sided criterion (leaf 6): the two-sided limit exists iff both one-sided limits exist and are equal, in the extended sense (`+inf` and `+inf` agree; `+inf` and `-inf` give `DNE`, with `UnsignedInf` only in the complex setting). The result keeps both sides in `side_values_kind`.
5. **`DNE` witness**: two different one-sided values -> `LimWitness.kind = 0` with both values (leaf 20: `abs(x)/x`, left `-1`, right `+1`; stamp `WitnessPair`).

## 7.11 Limits at infinity and substitution (rung 10)

Two reductions. (a) **Rational dominance** (leaf 13): for `R = P/Q` read the degrees and leading coefficients; at `-inf` the sign picks up `(-1)**(m - n)`. (b) **Substitution `t = 1/x`** (or `t = 1/|x|` per sign of infinity) maps `x -> +-inf` to `t -> 0+`/`0-` so the finite-point machinery (rungs 3, 7, 11) applies; this is used when the series rung is cheaper at a finite point than the asymptotic expansion, with the **side tracked**: `x -> +inf` becomes `t -> 0+`, `x -> -inf` becomes `t -> 0-`. For radicals the substitution differs by sign (`sqrt(x**2) = |x|`): leaf 18 (`+inf`, result `a/2`) and leaf 19 (`-inf` with `+ x`, result `-a/2`) are two different leaves, not one rule with a sign flip applied blindly. A numeric check of leaf 18 with `a = 3`, `b = 5`, `x = 1e6`: `sqrt(x**2 + 3x + 5) - x = 1.500001375` against `a/2 = 1.5`; the conjugate form `(a*x + b)/(sqrt(x**2 + a*x + b) + x)` gives `1.500001375` without the cancellation of the direct form.

## 7.12 Exponential indeterminate forms via logarithm (rung 11)

For `f**g` with form `1**inf`, `0**0`, `inf**0` (leaf 9): **require `f > 0` on the punctured neighbourhood** (else the logarithm does not exist; for `0**0` with `f = 0` identically the form is not indeterminate), rewrite `f**g = exp(g * ln f)`, and ask the ladder for `L = lim g*ln f` (a `0*inf` form -> rung 3). Conclusion by the *continuity of `exp`* (leaf 5): `L` finite -> `e**L`; `L = +inf` -> `+inf`; `L = -inf` -> `0` (side `0+`); `L` does not exist -> the power has no limit **only if** a witness for `L` is available (`exp` is injective and continuous: two subsequences with different `L` give different limits, `DNE` with `WitnessPair`). The three forms in practice: `1**inf`: `ln f ~ f - 1` so `L = lim g*(f - 1)` (the `e`-type rows, leaves 23-25); `0**0`: `x**x -> 1` at `0+` since `x ln x -> 0` (leaf, P01.C02); `inf**0`: `x**(1/x) -> 1` at `+inf`. Numeric sanity: `x**x` at `0+` is `0.99312` at `1e-3`, `0.9999862` at `1e-6`, `0.99999998` at `1e-9`; `x**(1/x)` at `1e3` is `1.00693`.

## 7.13 Sequences versus functions, Cesaro/Stolz, monotone limits (rung 12)

A **sequence** request has a `Discrete` index. Transfer rules (each with its condition):

- **Function -> sequence**: if `lim_(x->inf) f(x) = L` then `lim_n f(n) = L`; the converse is false (`sin(pi n)` tends to `0` along integers while `sin(pi x)` has no limit): the planner uses the transfer *only* in this direction, and a sequence limit proved by the function limit is stamped with that implication. Real variable techniques (L'Hopital, series) therefore apply to sequences through the function.
- **Stolz-Cesaro** (leaf 214): `lim a_n/b_n = lim (a_(n+1) - a_n)/(b_(n+1) - b_n)` for `b_n` strictly monotone and `-> +inf` (or both `-> 0`). Hypotheses are checked; the discrete analogue of L'Hopital's non-conclusion applies (no limit of the difference quotient -> `Pass`).
- **Cesaro means** (leaf 135, 1104): `a_n -> L` implies `(a_1 + ... + a_n)/n -> L`; the converse is not used (a Cesaro limit does not give the ordinary limit, except under a Tauberian condition, which is a P07 rule the planner checks). Summability-method limits are separate requests (`LstReqKind.OfSum` with a method tag).
- **Monotone bounded** (P03.C04): converges; value from a majorant sequence, or the fixed point of a recurrence `x_(k+1) = g(x_k)` when `g` is continuous: solve `x* = g(x*)` (solve-engine hand-off) and verify `|g'(x*)| < 1` by the derivative GST for the **rate** (`|lambda_2/lambda_1|**k` for power iteration, `1 - 1/r` for the logistic map at `1 < r < 3`, `(1 + sqrt 5)/2` for `x -> 1 + 1/x`).
- **Subsequence witnesses**: `DNE` for sequences is certified by two subsequences with different limits (`(-1)**n`: even/odd), `LimWitness.kind = 2`.

Numeric check of a Stolz instance: `lim (1**2 + ... + n**2)/n**3 = 1/3`; the difference quotient is `n**2 / (n**3 - (n-1)**3) = n**2/(3n**2 - 3n + 1) -> 1/3`; at `n = 1000` the original is `0.3338335` and the quotient `0.3336669`, both consistent with `1/3`.

## 7.14 Multivariable limits (rung 13)

A limit `lim_((x,y)->(a,b)) f` exists iff for every `eps` there is `delta` independent of the path. The planner has two outcomes with certificates:

**Non-existence (witness).** *Path tests*: restrict `f` to a family of curves through the point (lines `y - b = m (x - a)`, parabolas `y - b = m (x - a)**2`, the axes, spirals) and compute the **path limit** `phi(m)` symbolically with the univariate engine. If `phi` is non-constant (two parameters `m1 != m2` with different path limits, or one path diverging) the limit **does not exist**: `LimWitness.kind = 1`, stamp `WitnessPair` (rigorous: two explicit paths with exact limits). Example `x*y/(x**2 + y**2)`: path limit `m/(1 + m**2)` (leaf 961). **Iterated limits** differing (`lim_x lim_y` versus `lim_y lim_x`) is `LimWitness.kind = 5`, a witness for non-existence of the double limit but *not* equivalent to it; equal iterated limits prove nothing (leaf 972: iterated limit `0` of the same `xy/(x**2+y**2)` whose double limit does not exist).

**Existence (certificate).** *Polar substitution* `x = a + r cos t`, `y = b + r sin t`, `r -> 0+`: if `|f - L| <= h(r)` with `h(r) -> 0`, uniformly in `t`, the limit is `L`; the bound `h` is extracted by the squeeze machinery (bounded angular factor times a power of `r`). The result is an **epsilon-delta certificate** (`EpsilonCertified`, rigorous): for `x**2 y / (x**2 + y**2)`, `|f| = r |cos**2 t sin t| <= (2/(3 sqrt 3)) r <= r`, so `delta = eps` works (leaf 941). Numeric check of the bound: the maximum of `|f|` over the circle `r = 0.01` is `0.003849 = 0.3849 r` (`2/(3 sqrt 3) = 0.3849`), below `r = 0.01`. Also: *composition with a univariate function* (`g(x,y) -> c` and `h` continuous), *product with a bounded function*, *homogeneity degree* (`f(tx, ty) = t**k f(x,y)`: `k > 0` and bounded angular part -> `0`; `k = 0` and non-constant angular part -> `DNE`), and *directional/Frechet* limits (P06.C02) as the same machinery with the direction fixed. A limit along every line **proves nothing** (the refusal rule), and a failed search for a witness gives `Undetermined`, never `DNE`.

## 7.15 Complex limits (rung 14)

Limits in the Riemann sphere (leaf group P06.C03-C04): direction-free by definition, so there is no side; `z -> inf` is `w = 1/z -> 0`. Poles give `UnsignedInf` (`|f| -> inf`), essential singularities give `Oscillating`/`DNE` (Casorati-Weierstrass / Picard rows: `e**(1/z)` at `0` has no limit in the sphere; witness: `z -> 0+` gives `+inf`, `z -> 0-` gives `0`). Techniques: Laurent expansion (series engine) for the leading term, residue-engine hand-off for the **order of a pole** (`min m` with `lim (z - z0)**m f(z)` finite nonzero) and for `lim (z - z0) f(z)` residues, real-variable reductions for `Re`/`Im`/`|z|` rows (`Re(z)/|z|` has path limit `cos(theta)`: `DNE`, leaf of P06.C04). Branch points: the principal branch is recorded in `LstCond.branch`, and approaching a cut from either side is a two-sided split as in 7.10. Abel's theorem (leaf 1003) for radial limits of power series is a *conditional* rule: `sum a_n` convergent is checked by the series engine before `lim_(r->1-)` is taken.

## 7.16 Limits of integrals, sums and products (rung 15)

A limit **of an integral** `lim_n integral f_n` is never evaluated by moving the limit inside without the hypothesis. The planner has three exits:

1. **Closed form first**: ask the integral engine ([`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md)) for `F_n = integral f_n` as a function of `n`; then rung 1-12 on `F_n` (limits do not need interchange at all). `integral(0..n) (1 - x/n)**n x dx = n**2/((n+1)(n+2)) -> 1 = Gamma(2)` (leaf 1152 with `s = 2`; exact formula checked by Simpson at `n = 10`: `0.757576`).
2. **Interchange under a theorem** (leaves 64, 1068-1073): **Dominated convergence** needs `f_n -> f` a.e. and an integrable `g` with `|f_n| <= g` (witness `g` built by squeeze rules, the `Absolute` bound recorded in `LstCond.interchange = 1`); **Monotone convergence** needs `0 <= f_n` increasing (`interchange = 2`); **Fatou** gives `integral liminf f_n <= liminf integral f_n` (a *bound*, `Mode`-like inequality result, not a value); **uniform convergence on a finite interval** (`interchange = 3`); **Riemann sums** (rewrite `(1/n) sum f(k/n) -> integral(0..1) f`, `f` Riemann integrable). If no hypothesis can be established the result is `E16014` for the interchange, and the planner continues with exit 1 or the numeric ladder; **it never reorders silently**.
3. **Asymptotic evaluation**: Laplace's method, stationary phase, Watson's lemma (P07.C01, 7.9), Riemann-Lebesgue (leaves 834-835, 1091: `integral f(x) cos(n x) dx -> 0` for `f in L**1`), Frullani-type limits; each rule's hypotheses (`f in L**1`, smooth maximum, ...) are *checked*.

The standard failure is the **escaping mass**: `f_n(x) = n e**(-n x)` on `[0, 1]` has `integral f_n = 1 - e**(-n) -> 1`, but `f_n -> 0` pointwise for `x > 0`, so `integral lim f_n = 0 != 1`; no integrable dominating function exists, `interchange` is refused, and the result is routed to the nascent-delta family (rung 16: `f_n -> delta` weakly). Numbers: `1 - e**(-5) = 0.99326`, `1 - e**(-20) = 0.999999998`. For **sums and products** (`OfSum`, `OfProduct`): partial sums are a sequence (rung 12), `Cesaro`/`Abel` summation requires the method tag, infinite products reduce to `exp(sum ln)` when the factors tend to `1` and `sum |a_n|` converges (conditions recorded), Wallis and Stirling products (`prod 4k**2/(4k**2 - 1) -> pi/2`, P04.C06) by table or by the hand-off to the sequences/series engines.

## 7.17 Mode results: distributional, stochastic, topological, categorical (rung 16)

The rows and rules of P08, P09, P10 (`delta`, `topo`, `prob` classes: 124 leaves) are limits whose result is **not a number**: a nascent kernel converges to `delta(x)` *weakly* (Poisson kernel `P_r -> delta_periodic` as `r -> 1-`, Fejer kernel, the sinc kernel which is not positive), `X_n -> X` *in distribution but not in probability*, a categorical limit is an object (`pullback A x_X B`), an ultralimit is a cluster point, a Gromov-Hausdorff limit is a space. The LST handles them as `LimValueKind.Mode` results: the tag names the **mode** (weak, a.s., in probability, in `L**p`, in distribution, pointwise, uniform, Gamma-convergence) and the **implication lattice** is applied as a refusal rule (a.s. => in probability => in distribution; uniform => pointwise; the converses are *not* inferred). Numeric extrapolation is never run on a `Mode` result. The `Sokhotski-Plemelj` formula (`1/(x - i eps) -> PV 1/x + i pi delta(x)`) is a `Mode` rule with an explicit distributional result and a condition (test function class).

## 7.18 Numeric fallback ladder with certified-interval flagging (rung 17)

Used when every symbolic rung passes, when the wish is `Value` and the cost model prefers it, or to **cross-check** a symbolic result (8.4). The numeric ladder **never reports a guess as exact**.

| Step | Method | Output flag |
| :-: | :--- | :--- |
| N0 | Sample the expression at a deterministic sequence approaching the point (`h_k = h0 * q**(-k)`, geometric, both sides unless side given; at infinity `x_k = x0 * q**k`) in **extended precision** (double-double, 106 bits, or the arbitrary-precision type when the compile target has one); cancellation guard: if the working precision loses more digits than it has the sample is discarded | `Sampled` |
| N1 | **Convergence-pattern fit**: estimate the exponent `p` from successive differences (`d_k ~ c q**(-p k)`) and check consistency across three triples; inconsistent -> not a power-law, go to N3 | exponent recorded |
| N2 | **Richardson extrapolation** (leaf 1471): for `A(h) = A + c1 h**p + c2 h**(2p) + ...`, `(2**p A(h/2) - A(h))/(2**p - 1)` eliminates the leading error; iterate (Romberg-type triangle) to the working tolerance | `Extrapolated` |
| N3 | **Epsilon algorithm (Wynn)** / **Levin** `u`/`t` transforms for sequences with unknown error structure (alternating, logarithmic) | `Extrapolated` |
| N4 | **Interval enclosure**: when a *Taylor model* (series reply with a rigorous remainder) exists, evaluate the expansion on an interval; the enclosure `[err_lo, err_hi]` is a **certified interval** | `err_is_rigorous = 1` |
| N5 | Path search for witnesses (multivariable): deterministic low-discrepancy sampling of directions and curves to *propose* two paths with different limits; the proposal is then **proved** by rung 13 with exact path limits | witness only |
| N6 | None converges to the tolerance: return `Undetermined` with the best cluster estimate | `Undetermined` |

**Flagging rule (invariant).** `LimResult.err_is_rigorous = 1` iff the interval comes from N4 (or from a proved remainder). Everything from N0-N3 is `Extrapolated` with an *estimated* interval; the value kind is `Finite` only with the estimate and is rendered as a number with a tilde in diagnostics, **never** inserted as an exact constant, never folded by `$const`, and never used as a witness for `DNE`. Catastrophic cancellation is the reason N0 uses extended precision: `(e**x - 1 - x)/x**2` in plain `f64` returns `0.49996218` at `x = 1e-6` and `-0.6077` at `x = 1e-8` (true value `0.5`); `expm1`-based evaluation gives `0.50001667` at `x = 1e-4`. Richardson check: `(1 + 1/n)**n` is `2.7169239` at `n = 1000` and `2.7176026` at `n = 2000`; `2*a_2000 - a_1000 = 2.7182812` (error `6.2e-7`, against `6.8e-4` for `a_2000`), consistent with `e = 2.7182818` and an `O(1/n**2)` residual.

---

# 8. COMPOSITION, CONDITIONS & VERIFICATION

## 8.1 Algebra of limits and result composition over the tree

Tendency composition is a finite table over the classes of 6.3, extended-real arithmetic with explicit indeterminate cells (these are exactly the **seven forms** of `IndetForm`). Rows give the left tendency, columns the right.

| `a (op) b` | `Z` | finite `Y`/`J` | `P` | `M` |
| :--- | :--- | :--- | :--- | :--- |
| `a + b`, left `Z` | `Z` | `Y` (value `b`) | `P` | `M` |
| `a + b`, left `P` | `P` | `P` | `P` | **`inf - inf`** |
| `a * b`, left `Z` | `Z` | `Z` | **`0 * inf`** | **`0 * inf`** |
| `a * b`, left `Y` | `Z` | `Y*Y` | `P` if `Y > 0` else `M` | `M` if `Y > 0` else `P` |
| `a * b`, left `P` | **`0 * inf`** | `P` if `b > 0` else `M` | `P` | `M` |
| `a / b`, left `Z` | **`0/0`** | `Z` | `Z` | `Z` |
| `a / b`, left `Y` | `+-inf` by side of `Z` | `Y/Y` | `Z` | `Z` |
| `a / b`, left `P` | `+-inf` by side of `Z` | `P`/`M` by sign | **`inf/inf`** | **`inf/inf`** |
| `a ** b`, left `J` | `J` | `J` | **`1**inf`** | **`1**inf`** |
| `a ** b`, left `Z` | **`0**0`** | `Z` if `b > 0` else `P` | `Z` | `P` |
| `a ** b`, left `P` | **`inf**0`** | `P` if `b > 0` else `Z` | `P` | `Z` |

Composition over the tree: results compose **bottom-up** by the table; a *determinate* parent never needs a rung. An indeterminate node is resolved by the ladder and its resolved tendency replaces the form tag, after which the parent is evaluated by the table again (`0*inf` at a child, resolved to `1`, makes the parent determinate). **Composition of limits is not linear in general**: the sum and product laws (leaves 2-3) require both limits finite, the quotient law (leaf 4) a nonzero denominator limit, the composition law (leaf 5) continuity of the outer function; the failure rows of P03.C03 are encoded as the refusals of each rule, and a refused composition keeps the **combined expression** as the request (the engine never splits `lim (f + g)` into two limits when one of them diverges).

## 8.2 Conditions and validity

Every result carries `LstCond`. The conditions that arise, with the rule that checks each:

| Condition | Source | Check |
| :--- | :--- | :--- |
| parameter guard (`a > 0`, `p > 0`, `Re s > 0`, `k integer`) | table `DomainGuard` | range of the `$param` (type-level interval) at plan time; unprovable -> `E16014` in `strict` |
| denominator nonvanishing on the punctured neighbourhood | quotient law, equality fusion | interval arithmetic on a dyadic family of shrinking neighbourhoods plus derivative-GST zero isolation |
| interchange hypothesis | limit of an integral / sum / derivative in a parameter | DCT/MCT dominating or monotone witness, uniform convergence on a parameter neighbourhood |
| branch | `ln`, `sqrt`, `**` with non-integer exponent, inverse functions | principal branch recorded; a side-dependent branch fixes the side |
| analyticity radius | series rung | radius from the series reply must exceed 0; the limit is taken inside it |
| parameter sign for infinity | `b*x -> +-inf` | sign of `b` must be known; unknown sign -> two conditional results (`b > 0`, `b < 0`) |

A result is **valid only under its conditions**; evaluation of a compiled plan with a parameter outside the recorded guard raises `E16014` (`LIM_COND_GUARD`).

## 8.3 Side policy

A plan stores the `LstSide` it is valid for. `Both` is stored only when the two one-sided sub-results were computed and agree (or when no node is `SideSensitive`). A request asked with `Both` that splits into different sides yields `DNE` with a `WitnessPair`; asked with `Right`/`Left` it returns the one-sided value even if the other side differs. `Radial`/`Path` sides are used by Abel, directional and multivariable path requests and are never merged into `Both`.

## 8.4 Verification stamps (soundness contract)

Every published result is stamped **by a method independent of the one that produced it** (a result produced by series is checked by sampling, a result produced by sampling is not exact):

| Stamp | Evidence | Rigorous |
| :--- | :--- | :-: |
| `Tabulated` | catalog row hit exactly (PHF + verified guard); the table itself is covered by the build test of 18.4 | yes (as the catalog) |
| `Sampled` | **sample-and-compare**: evaluate the expression at `n_points` (target 16) deterministic points approaching the point/infinity in extended precision, fit the leading behaviour, and require `|f(x_k) - L| / max(|L|, 1)` to decrease at the rate predicted by the leading remainder term and to fall below `tol_stamp`; for `+-inf` results: monotone growth beyond the declared bound | no |
| `SeriesProved` | series reply with a rigorous remainder bound and leading coefficients | yes |
| `EpsilonCertified` | explicit `delta(eps)` and the inequality chain (squeeze, polar bound), each inequality checked by interval arithmetic | yes |
| `WitnessPair` | two explicit sides / paths / subsequences with exactly known, different limits (or a divergence bound) | yes |
| `Extrapolated` | N2-N3 result, estimated interval | no |
| `ProvenNone` | a cited theorem proves non-existence (divergence of `sum 1/n`, `sin(1/x)` at `0`) | yes |
| `Unverified` | allowed only with `allow_unverified` | no |

`Sampled` failing (the samples disagree with the claimed value) -> the candidate is discarded (`E16013` recorded), the ladder continues; if all candidates fail the request ends `E16013`. A symbolic closed form that `Sampled` cannot confirm because of precision is *not* published as `Finite`; it is published `Undetermined` with the candidate attached.

## 8.5 `DNE`, `Oscillating` and `Undetermined` — the negative results

| Result | Meaning | Required certificate |
| :--- | :--- | :--- |
| `DNE` (sides) | one-sided limits exist and differ, or one is infinite and the other is not the same infinity | `WitnessPair` kind 0: both side values |
| `DNE` (paths) | multivariable path limits differ | `WitnessPair` kind 1: two paths with exact limits |
| `DNE` (subsequences) | two subsequences with different limits | `WitnessPair` kind 2 |
| `DNE` (divergence) | unbounded without a sign, or divergent by a cited bound | kind 3: lower bound of `|f|` on a sequence tending to the point |
| `Oscillating` | bounded, with `limsup > liminf` | kind 4: both values; `limsup`/`liminf` attached (`sin(1/x)` at `0`: `[-1, 1]`) |
| `Undetermined` | no rung decided, no witness found | none; **never** reported as `DNE` |

Consequence: a failed L'Hopital, a failed squeeze, a failed path search are all `Pass`, never `DNE` (7.7, 7.5, 7.14). The container's `LimitDoesNotExist` (E8222) is the *tree-level* lookup result; the LST turns it into a `DNE` only when the witness of the catalog row is re-established on the *actual* expression.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Memoized limit DAG** (`LimitMemoCache`): a request is keyed by `(hc_id(expr), point, side, assumptions_hash)`; the same sub-limit used by several requests is planned once.
- **Tendency cache**: the `tend` of every hash-consed node *at a given point* is stored in the memo (the `0/0` that appears in many requests is classified once).
- **Hoisting**: loop-invariant requests (4.4) and requests with identical keys across call sites are shared.
- **Constant folding**: a `$const` request with a `Finite` rigorous or tabulated result is folded; `Extrapolated` results are never folded.
- **Side batching**: the two one-sided sub-requests of a split share all subexpression work.

## 9.2 Cost model and method dispatch

Costs are in model units (target-tunable, not measurements): `c_direct = 1`, `c_table = 2`, `c_alg = 10 + 2*nodes`, `c_squeeze = 20`, `c_growth = 30 + 15*tower`, `c_lh = 25 + 40*depth*swell`, `c_series = 60 + 30*order` (+ peer latency), `c_asym = 40`, `c_multi = 50 + 20*paths`, `c_int = 100` (+ integral-engine latency), `c_num = 200 + 40*n_points`.

| Situation | Choice |
| :--- | :--- |
| Table hit | rung 2, stop |
| `0/0` with a vanishing common factor | rung 3 (cancel) before 6/7 |
| `0/0`, expected first non-vanishing order `>= 3` | rung 7 before rung 6 (`lh_series_switch`) |
| `0/0`, orders 1-2, simple derivatives | rung 6 (cheap: two derivative plans) |
| `inf/inf` of a tower | rung 5 (Gruntz) before 6 (derivatives swell) |
| `0*inf` | invert the factor whose derivative plan is smaller (node count of `d f`, `d (1/g)`) |
| `1**inf`, `0**0`, `inf**0` | rung 11 always, then the best of 3/6/7 for `g ln f` |
| `OfIntegral` | closed-form integral first when the integral engine's cost estimate is below `c_int`; else interchange theorem; else numeric |
| `Value` wish, deep tower, high order | rung 17 first, symbolic verified later |
| Two rungs of equal expected cost | speculative race (12.1), deterministic tie-break (12.6) |

## 9.3 CSE, canonicalization and rewrite hygiene

Common sub-expressions are hash-consed once; rewrites (rationalisation, `exp(g ln f)`) produce new nodes interned through the same table and are checked by the **identity test** of 7.4. Constants such as `ln(a)` appear once. Rewriting never moves the limit variable out of its quantifier scope (SSA versioning of 4.2).

---

# 10. CROSS-ENGINE HAND-OFFS

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow the protocol of the IST (`IstHandoff`, [`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md) section 10), specialised here:

```vetra
$struct: LstHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # LstPeer: 0 Deriv, 1 Series, 2 Sequences, 3 Integral, 4 Residue, 5 PartialFractions, 6 FuncApprox, 7 Solve, 8 FactorExpand, 9 Transform
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16018; 0: the rung is simply skipped
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals. Peer sibling engines are written in parallel; their file names follow the `<catalog>-shadow-tree-engine.md` convention and are **PENDING CONVENTION** until all exist.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md) |
| 1 | Series engine | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) |
| 2 | Sequences engine | [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), catalog [`sequences.md`](../../math/sequences/sequences.md) |
| 3 | Integral Shadow Tree | [`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../integral/integrals.md) |
| 4 | Residue engine | [`residues-shadow-tree-engine.md`](../residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../residues/residues.md) |
| 5 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md) |
| 9 | Transform engines (asymptotics of transforms, Tauberian) | [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md) |

## 10.1 Derivative GST: L'Hopital on derivative plans

```vetra
$struct: DerivRequest { u32 expr; u32 var; u8 order; u8 want; u64 tc; }     # want: 0 plan handle, 1 symbolic expression, 2 both
$struct: DerivReply   { u32 plan; u32 expr; u8 nonvanishing; u8 status; }   # nonvanishing: 1 if the derivative was shown nonzero on the punctured neighbourhood
```

Used for: the two derivative plans of L'Hopital (7.7), with `nonvanishing` answering the `g' != 0` hypothesis; the sign of a derivative for monotonicity and side analysis; the contraction factor `|g'(x*)|` of fixed-point sequences (7.13); the Leibniz-type differentiation of a `Parametric` limit (`d/da lim = lim d/da` under uniform convergence). The GST in turn calls the LST for **definitional limits** (the difference quotient, the Frechet row) when a derivative is requested from first principles. The two trees reference each other's summaries only.

## 10.2 Series engine: Taylor, Laurent and asymptotic expansions with order tracking

```vetra
$struct: SeriesRequest { u32 expr; u32 var; u8 point_kind; f64 point; u8 side; u8 kind; u8 order_lo; u8 order_hi; u64 tc; }   # kind: 0 Taylor, 1 Laurent, 2 Puiseux/asymptotic at inf, 3 with ln-terms
$struct: SeriesReply   { u32 terms; u8 order_reached; u32 leading_coeff; i32 leading_exp; u32 remainder_bound; u8 rigorous; f64 radius; u8 status; }
```

The LST asks for orders `order_lo..order_hi`, receives the expansion up to `order_reached`, the first non-vanishing `(leading_coeff, leading_exp)`, a remainder bound (`rigorous` marks a proved bound, upgrading the stamp to `SeriesProved`) and the convergence radius. If `order_reached = order_hi` and the leading terms still vanish, the LST increases the request order once by `order_step` (target 2) up to `series_order_max`, then `Pass`. The series engine uses the LST in return for **radius of convergence** and **term-limit** requests (ratio/root-test limits), and for limits of expansion coefficients.

## 10.3 Integral engine: limits of integrals and improper-integral endpoints

```vetra
$struct: IntegHandoffReq { u32 expr; u32 var; u32 lo; u32 hi; u8 want; u64 tc; }      # want: 0 closed form in the parameter, 1 value
$struct: IntegHandoffRep { u32 value; u8 conv; u8 stamp; u32 domain_nodes; u8 status; }
```

The LST asks for `F(n) = integral_(lo(n))^(hi(n)) f(x, n) dx` in closed form (rung 15, exit 1) and then takes the limit itself; it also asks for **convergence class** (absolute / conditional / divergent) to decide interchange. The IST ([`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md) section 10.3) asks the LST (`LimitRequest`/`LimitReply` there) for endpoint limits, Frullani `f(0)`, `f(inf)`, and `f(x) ~ c x**e` order for the `p`-test; the LST answers with value kind, side, leading coefficient and exponent. No cycle: a limit of an integral calls the IST only on strictly smaller integrands (the measure of 7.1 includes the integral nesting depth).

## 10.4 Residue engine, sequences engine, partial fractions, function approximation

- **Residue engine**: the pole order and the residue of `f` at `z0` are limits `lim (z - z0)**m f(z)` (7.15); the residue engine calls the LST for them and the LST calls it for Laurent-based leading terms of meromorphic expressions. `ResidueRequest { u32 expr; u32 var; u32 point; u8 want; }` (want: 0 pole order, 1 residue, 2 principal part).
- **Sequences engine**: rung 12 hands recurrence limits, Stolz-Cesaro quotients, subsequence structure and monotone bounds to the sequences engine; it asks the LST for `lim_(x->inf)` of the real-variable extension.
- **Partial fractions / factor-expand**: rung 3 asks for a factorization (`FactorRequest`) of numerator and denominator to cancel the vanishing factor, and the partial-fraction engine for rational dominance expansions at infinity.
- **Functional-approximation tree**: rung 17 N4 requests *rigorous error bounds* of approximants (Chebyshev/Pade) to build a certified interval; the engine supplies the enclosure, the LST flags it `err_is_rigorous = 1` only if the engine's reply says so.
- **Solve engine**: fixed points and breakpoints (`x* = g(x*)`, predicate boundaries).
- **Transform engines**: asymptotics of a transform at its boundary (initial/final value theorems, Tauberian conditions, Riemann-Lebesgue decay of a Fourier transform) are LST requests whose hypotheses (`f in L**1`, regularity) the transform engines certify.

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

**Summaries.** `FunctionLimSummary` is computed bottom-up over the call graph; recursive SCCs reach a fixed point (monotone on `depends_on_param`, `growth_order` joins in the order `-1 < 0 < +1 < 100`). A cached `tend_at_inf` and `growth_order` for a function used inside other functions' limit expressions makes `limit(g(x), x, inf)` on a call to `g` an `O(1)` lookup when `g`'s summary is exact.

**Incrementality.** A plan depends on (a) the function's typed-AST hash, (b) the Limit Tree SHA, (c) the SHA of each peer tree it consulted (recorded as rule ordinals), (d) the summaries of its callees. Editing one function invalidates only its LST, summary, plans and code, and its callers *iff* the summary changed. A catalog patch invalidates only plans that recorded a changed ordinal (2 SHA compares per plan). Hot reload follows the epoch protocol of 12.4.

## 11.1 Class-level & `$ppl`-level synthesis

- A **class** with `$param` fields yields a `ClassLimSummary`: for each limit-returning method, the dependency of the *limit value* on each field and the `LstCond` it needs (e.g. `a > 0`). The limit of a method `m(x; a, b)` as `x -> inf` is a closed form in `(a, b)` and is shared by all instances; differentiating it by a field goes through 10.1.
- **`$ppl` pipelines**: a limit of a stage chain `s1 |> s2 |> s3` is the composition law (leaf 5) stage by stage while every stage is continuous at the previous stage's limit; otherwise the stage that breaks continuity is the point where the tendency algebra must resolve an indeterminate form. A pipeline whose stages tend to `0`, `inf`, `0` in turn is a `0 * inf` pattern across stage boundaries and is reported as an indeterminate pipeline, resolved by fusing the stages (inlining) into one expression.
- **Training loops** (gradient flow, step-size schedules, large-width limits): `Sequence` requests on the update recurrence with the contraction certificate of 7.13; the LST never proves convergence of a loop whose update depends on mutable external state.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `lst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `lst_match_level[h]` | `(def_id, h)` | level `h-1` (tendencies) | no (intra-function data-flow) |
| `lst_side_region` | `(request_id)` | matched expression | no |
| `lst_rung[k]` | `(request_id, technique, attempt)` | region; sub-request results | no |
| `lst_handoff[e]` | `LstHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `lst_verify` | `(result_id)` | candidate; independent stamp method | no |
| `lst_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `lst_plan` | `(def_id, request, wish, tol, O)` | verified results | no |
| `lst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `LHopital` and `Series` on a `0/0` of comparable cost, or the two sides of a split): the first **verified** result wins by the deterministic tie-break of 12.6; losers are cancelled and their partial results kept in the memo cache.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per Limit Tree SHA |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC queue feeds `lst_build`; overflow is `E16017`.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, Limit Tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic extrapolation (N0-N2)** while the symbolic plan compiles, flagged `Extrapolated`; it never blocks the executing routine and never presents the interim number as exact.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `LIM_*` opcode group (PENDING CONVENTION: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`, the GST proposes `0x70..0x7F`, the IST `0x80..0x8F`; this spec proposes `0x90..0x9F` for `LIM_EVAL_VALUE`, `LIM_SIDE_SELECT`, `LIM_COND_GUARD`, `LIM_RICHARDSON`, `LIM_SAMPLE_SEQ`, `LIM_WITNESS`, `LIM_TEND`, `LIM_MODE`).
- **Tier-2**: stencils for `LIM_RICHARDSON` and `LIM_SAMPLE_SEQ` (extended-precision sample loop, copy-and-patch) and `LIM_EVAL_VALUE`.
- **Tier-3**: closed values enter the sea-of-nodes graph (constant propagation); extrapolation kernels are vectorized across parameter vectors.
- **Deopt**: `LIM_COND_GUARD` (condition violated at run time) raises `$deopt` to Tier-1, which selects the other conditional result or the extrapolation fallback; the plan is re-specialized in the background.

## 12.6 Determinism

LST node numbering is the AST id; region dense indices are assigned in post-order; sets are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); sample points are `h0 * q**(-k)` with `h0, q` fixed by `LstConfig` (and path-search directions from a PRNG seeded by `(plan_hash, node_id)`); **speculative rung races** are decided by a fixed rule (lowest `LstTechnique` value among *verified* results, then smallest value-expression node count, then hash-cons id), never by completion order.

---

# 13. EMISSION: VIR, BYTECODE, EXTRAPOLATION KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives |
| :--- | :--- |
| the program (`limit(f, x, a)` call site) | the value expression (folded constant, or a small closed form in the `$param`s), plus the condition guard and side tag |
| IST / series / sequences / residue engines | `LimitReply`-style records: value kind, side, leading coefficient and exponent, rigor flag |
| diagnostics / REPL | the trail (`LimStep`s), witness, stamp, conditions, `--emit=lim-trace` |
| numeric callers | a `Numeric` kernel with `[err_lo, err_hi]` and `err_is_rigorous`; the type distinguishes it from an exact value |

## 13.2 VIR `lim.*` group (PENDING CONVENTION)

`lim.value`, `lim.side`, `lim.guard`, `lim.witness`, `lim.sample`, `lim.richardson`, `lim.mode`; each carries the `plan_hash` for deopt and cache identity. Value-producing ops fold under the existing constant-propagation pass **only** when the stamp is rigorous.

---

# 14. PUBLIC API (`$std::tree::limit::shadow`)

```vetra
at $env:$path::$default <- "std.tree.limit" get { "LimitTree", "RuleRef", "LimitEmitter", "GruntzAsymptotic", "LimitMemoCache", "ExprDag" }

$struct: LstConfig {
    $field: u32 max_region_nodes;          # safety cap, default 4_194_304
    $field: u32 inline_budget;             # callee inline threshold (VIR cost units)
    $field: u16 ladder_budget;             # rung applications per request (default 256, target)
    $field: u8  lh_depth;                  # L'Hopital applications cap (default 6)
    $field: u8  lh_growth_factor;          # expression-swell guard (default 4)
    $field: u8  lh_series_switch;          # first-vanishing-order at which rung 7 is preferred (default 3)
    $field: u8  series_order_max;          # Taylor/Laurent order cap (default 8)
    $field: u8  tower_max;                 # Gruntz tower height cap (default 4)
    $field: u8  n_points;                  # sample points per stamp (default 16)
    $field: f64 tol_stamp;                 # sample-and-compare tolerance (default 1e-9)
    $field: f64 h0; $field: f64 q;         # sample sequence h_k = h0 * q**(-k) (defaults 1e-2, 2.0)
    $field: u8  strict;                    # 1 = condition/interchange uncertainty is an error
    $field: u8  stamp_tabulated;           # 1 = also sample table hits
    $field: u8  allow_numeric_fallback;    # extrapolation when the symbolic ladder fails
    $field: u8  allow_unverified;          # 1 = publish Unverified results (flagged, never cached in L1)
    $field: u8  numeric_first;             # 1 = enable the numeric-first rule of 9.2
    $field: u32 lanes_pow2;                # 2^k matching lanes
    $field: u32 max_eval_text_bytes;       # $eval text cap
}

$cls: "LstRuleAutomaton" {                 # compiled RegexSet of tendency + fusion transitions
    $static $method: "compile"(&LimitTree tree, &RegexLimits limits) -> $handle[Result[$own LstRuleAutomaton, LstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];                                                                    # RegexSet.matches
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "LimitShadowTree" {                  # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[LstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"tend_of"($self_ref, u32 ast_id) -> Tend;
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"summary"($self_ref) -> &FunctionLimSummary;
}

$cls: "LstBuilder" {
    $static $method: "new"(&LimitTree tree, &LstRuleAutomaton automaton, LstConfig cfg) -> LstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[LimitShadowTree, LimError]];          # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[LimitShadowTree, LimError]];                # regex lexer path
}

$cls: "LstPlanner" {
    $static $method: "new"(&LimitTree tree, &LstPeers peers) -> LstPlanner;
    $async $mtd:"plan"($self_ref, &LimitShadowTree lst, u32 request_node, LstWish wish, f64 tol, u64 tc) -> $handle[Result[LimPlan, LimError]];   # stages D-E
}

$struct: LstPeers {                        # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle series; $field: $handle sequences; $field: $handle integral; $field: $handle residue;
    $field: $handle partial_fractions; $field: $handle func_approx; $field: $handle solve; $field: $handle factor_expand; $field: $handle transform;
}

$cls: "LstEmitter" {
    $static $method: "new"(&LimitEmitter emitter) -> LstEmitter;
    $async $mtd:"emit_vir"($self_ref, &LimPlan plan, u64 tc) -> $handle[Result[$buf[u8], LimError]];                          # lim.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &LimPlan plan, u64 tc) -> $handle[Result[$buf[u8], LimError]];                     # Tier-1 LIM_* ops
    $async $mtd:"emit_extrap_kernels"($self_ref, &LimPlan plan, u64 tc) -> $handle[Result[$arr[u32], LimError]];              # Tier-2/3 kernel ids
}

$cls: "LstAsyncService" {                  # query-cached async front
    $static $method: "start"(&LimitTree tree, LstPeers peers, LstConfig cfg) -> LstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionLimSummary, LimError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, LstWish wish, f64 tol, u64 tc) -> $handle[Result[LimPlan, LimError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, LstWish wish, f64 tol, u64 tc) -> $handle[Result[LimPlan, LimError]];    # $eval path, canonical-hash cached
    $async $mtd:"limit_reply"($self_ref, LimitRequest req, u64 tc) -> $handle[Result[LimitReply, LimError]];                  # called by the IST / series / sequences / residue engines
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                   # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> LimPlanGuard;                                                                      # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> LstStats;
}

$cls: "LimPlanGuard" {                     # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &LimPlan;
}

$struct: LimitRequest { u32 expr; u32 var; u8 point_kind; f64 point; f64 point_im; u8 side; u64 tc; }   # point_kind: wire codes below; side: LstSide (the IST's request shape, section 10.3 there, plus the complex-point fields of the residue engine, residues 10.3)
# point_kind (wire): 0 finite real (= LstPoint.Finite), 1 +inf (PlusInf), 2 -inf (MinusInf), 3 finite complex point (point = Re, point_im = Im),
#                    4 complex infinity along a ray (modulus -> inf, direction = angle in degrees in `point`, side = Radial); an unqualified complex infinity (LstPoint.ComplexInf) is sent as kind 4 with side = Complex
```

**Complex-point fields.** `point_kind` 3-4 and `point_im` are the fields the residue engine uses ([`residues-shadow-tree-engine.md`](../residues/residues-shadow-tree-engine.md) 10.3); real-only requests (`point_kind` 0-2, `point_im = 0`) behave exactly as before. The wire codes 3-4 are request codes only: the internal `LstPoint` values 3-6 (`ComplexInf`, `Origin`, `Vector`, `Sequence`) keep their meaning inside the engine (`Origin` is sent as kind 0 with `point = 0`; `Vector` and `Sequence` points are not sent over this request).

```vetra
$struct: LimitReply   { u8 kind; u32 value; u32 leading_coeff; i32 leading_exp; u8 rigorous; u8 status; }   # kind: LimValueKind (0 finite, 1 +inf, 2 -inf, 3 unsigned inf, 4 DNE, 5 oscillating, 6 undetermined, 7 mode)
$struct: LstStats { u64 functions; u64 requests; u64 tend_resolved; u64 phf_hits; u64 regex_candidates; u64 regex_verified; u64 handoffs; u64 handoff_timeouts;
                    u64 lh_applied; u64 lh_guard_trips; u64 series_calls; u64 dne_witnessed; u64 extrapolated; u64 stamp_failures; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `lst_request_lifecycle_fsm`

```vetra
$struct: $state_lst_unseen        { $id: 0; u64 def_id; }
$struct: $state_lst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_lst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_lst_side_region   { $id: 3; u32 requests; u32 side_splits; }
$struct: $state_lst_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_lst_awaiting      { $id: 5; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_lst_verifying     { $id: 6; u32 result_id; u8 stamp_kind; }
$struct: $state_lst_planned       { $id: 7; u32 n_results; u64 cost_estimate; }
$struct: $state_lst_emitted       { $id: 8; u64 plan_hash; }
$struct: $state_lst_stale         { $id: 9; u64 old_plan_hash; u32 pins; }
$struct: $state_lst_failed        { $id: 10; str error_code; u32 node; }

$stmac: ($name <- "lst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_lst_unseen;

    $transition: ($from <- &$state_lst_unseen,      $to <- &$state_lst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_lst_classifying; }
    $transition: ($from <- &$state_lst_classifying, $to <- &$state_lst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_lst_matching; }
    $transition: ($from <- &$state_lst_matching,    $to <- &$state_lst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_lst_matching; }
    $transition: ($from <- &$state_lst_matching,    $to <- &$state_lst_side_region, $guard <- (all_levels_matched == true))     { $current_state <- &$state_lst_side_region; }
    $transition: ($from <- &$state_lst_side_region, $to <- &$state_lst_planning,    $guard <- (side_region_done == true))       { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_lst_awaiting; }
    $transition: ($from <- &$state_lst_awaiting,    $to <- &$state_lst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_lst_verifying; }
    $transition: ($from <- &$state_lst_verifying,   $to <- &$state_lst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_verifying,   $to <- &$state_lst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_lst_planned; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_lst_failed; }
    $transition: ($from <- &$state_lst_planned,     $to <- &$state_lst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_lst_emitted; }
    $transition: ($from <- &$state_lst_emitted,     $to <- &$state_lst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_lst_stale; }
    $transition: ($from <- &$state_lst_stale,       $to <- &$state_lst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_lst_classifying; }
}
```

An `Undetermined` result is a normal `planned` outcome (a stamped result of kind `Undetermined`), not a `failed` one; `failed` is reserved for budget exhaustion with the numeric fallback disabled, text errors, and mandatory hand-off failures.

---

# 16. ERRORS

Reused: container errors `E8221..E8228` ([`limit-tree-container.md`](./limit-tree-container.md) section 13: `LimitRuleNotFound` E8221, `LimitDoesNotExist` E8222, `LimitCatalogCorruptError` E8228) are *tree-lookup* errors and are carried unchanged inside `LimErrorDetail`; regex `E9290..E9299` (carried inside `LstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails. The LST's own errors use the assigned block **`E16011..E16018`** (the integral engine owns `E16001..E16008`; no overlap).

> **PENDING CONVENTION**: `LimError` -> `E16011..E16018` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16011..E16018")
$enum: LimError : u16 {
    LimNoMethod,               # E16011: ladder exhausted with value Undetermined and numeric fallback disabled, or an Opaque expression without @lim_rule
    LimNotFinite,              # E16012: a finite value was demanded (strict extraction) but the result is DNE, Oscillating, a signed/unsigned infinity or a Mode
    LimVerifyFailed,           # E16013: every candidate failed its stamp (samples disagree, identity test of a rewrite failed, extrapolation inconsistent)
    LimConditionUnproved,      # E16014: a guard, nonvanishing, branch or interchange (DCT/MCT/uniform convergence) condition could not be established in strict mode, or a plan was evaluated outside its recorded guard
    LimLhopitalGuard,          # E16015: L'Hopital termination guard tripped (cycle, expression swell, depth cap, no limit of f'/g') in strict mode; otherwise the rung just passes
    LimTextError,              # E16016: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    LimBudgetExceeded,         # E16017: ladder budget, wall-time budget, series order cap, build-queue backpressure or region-size cap exceeded
    LimHandoffFailed           # E16018: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: LimErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }       # rung = LstTechnique where the failure occurred (255 = n/a)
$struct: LstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| Undetermined with no catalog form, symbolic wish, numeric disabled | `E16011` |
| `limit_value!(abs(x)/x, x, 0)` (finite demanded) | `E16012` (the plain request returns `DNE` with a witness, not an error) |
| `limit_value!(1/x, x, 0, Right)` (finite demanded) | `E16012` (result `+inf`) |
| Candidate `a/2` disagrees with samples | `E16013`; candidate discarded, ladder continues first |
| Limit of an integral where no dominating function is found and `strict` | `E16014` (interchange unproved) |
| Plan with guard `a > 0` evaluated at `a = -1` | `E16014` (`LIM_COND_GUARD`) |
| `sinh/cosh` L'Hopital cycle in `strict` mode | `E16015` (non-strict: the rung passes and rung 3/5 succeeds) |
| `$eval` text too long / un-lexable | `E16016` |
| 256 rung applications, or series order cap, used without a verified result | `E16017` (numeric fallback still available) |
| Mandatory series call timed out | `E16018` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { LstReqKind, LstSide, LstPoint, LimValueKind, LstNodeKind, Tend, IndetForm, LstMatchSource, LstTechnique, LstStampKind, LstWish, LstFlag, LimError },
    $struct: { LstNodeHot, LstNodeCold, LstCond, LstStamp, LimStep, LimWitness, LimResult, LimPlan, FunctionLimSummary, LstConfig, LstStats,
               LstHandoff, DerivRequest, DerivReply, SeriesRequest, SeriesReply, IntegHandoffReq, IntegHandoffRep, LimitRequest, LimitReply,
               LimErrorDetail, LstMatchError, LstPeers,
               $state_lst_unseen, $state_lst_classifying, $state_lst_matching, $state_lst_side_region, $state_lst_planning, $state_lst_awaiting,
               $state_lst_verifying, $state_lst_planned, $state_lst_emitted, $state_lst_stale, $state_lst_failed },
    $obj:    { LstRuleAutomaton, LimitShadowTree, LstBuilder, LstPlanner, LstEmitter, LstAsyncService, LimPlanGuard },
    $stmac:  { lst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (`math` only: direct evaluation at the stated points, Richardson combination, polar sampling at 20000 angles, Simpson with 2e4 panels); the stated closed values agree with them to the digits shown. Node ids are illustrative; leaf ordinals and keys are from the container.

## 17.1 Example A — a class with `$param` fields: infinity limits, conditions, and differentiation of a limit

```vetra
$cls: "AsymptoticKernel" {
    $param: f64 a;  $param: f64 b;
    $mtd: "growth"($self_ref, f64 x) -> f64 { ret (1 + $self.a / x) ** ($self.b * x); }
    $mtd: "gap"($self_ref, f64 x) -> f64    { ret sqrt(x ** 2 + $self.a * x + $self.b) - x; }
}
$fn: "tails"(AsymptoticKernel k) -> (f64, f64) { ret (limit(k.growth, x, inf), limit(k.gap, x, inf)); }
```

- **Classification.** `a`, `b` are `Parameter`; the limit expressions are `Parametric` requests, point `PlusInf`.
- **`growth`**: `div/2 C P` -> `Z`; `add/2 C1 Z` -> `J`; `mul/2 W P` -> `P` (sign of `b` unknown: *two conditional branches*; the leaf has no guard so both give the same value); `pow/2 J P` -> `Fe1inf`; fusion row **leaf 25** (key `243fb69d`, also leaf 479, key `91b1adf6`): value `e**(a*b)`, stamp `Tabulated`. With `a = 2`, `b = 3`: `e**6 = 403.428793`; sample check `growth(1e3) = 401.0187`, `growth(1e5) = 403.4046`, `growth(1e7) = 403.4286` (monotone approach, error `O(1/x)` as predicted by the `-a**2*b/(2x)` leading remainder).
- **`gap`**: `sub/2 P V` -> `Fiinf-inf`; fusion row **leaf 18** (key `f19f6e65`): value `a/2`; `a = 3`, `b = 5`, `x = 1e6`: `1.500001375` against `1.5` (7.11).
- **Differentiation by a field** (the derivative GST differentiates the closed form `e**(a*b)`): `d/da = b*e**(a*b)`, `1210.286` at `(2, 3)`. The interchange `d/da lim = lim d/da` needs uniform convergence on a neighbourhood of `a`: the series engine returns `b*x*ln(1 + a/x) = a*b - a**2*b/(2x) + O(x**-2)` with a remainder bounded uniformly for `|a| <= 2.5`, `x >= 5` -> `LstCond.interchange = 3`, stamp `SeriesProved`. Check: `d/da growth(x) = b*(1 + a/x)**(b*x - 1)` at `x = 1e7` is `1210.2854`, against `1210.2864` (relative gap `8e-7`, as `O(1/x)`).

## 17.2 Example B — fused/composite recognition: `1**inf` through the exponential-log reduction and the series hand-off

`lim_(x->0) cos(x)**(1/x**2)`.

1. Flat lines (post-order): `call:cos/1 V` -> `J`; `pow/2 V C2` -> `Zp`; `div/2 C1 Zp` -> `P`; `pow/2 J P` -> **`Fe1inf`** (exp-log trigger). No table leaf matches (PHF miss), so rung 11.
2. Rung 11: `f = cos x > 0` on `0 < |x| < pi/2` (condition recorded); rewrite `exp(ln(cos x)/x**2)`; the exponent has form `0/0` (`ln cos x -> 0`, `x**2 -> 0`).
3. Rung 6 would cost two derivative plans and needs two applications; the cost model (9.2) sees the first vanishing order is 2 (< `lh_series_switch`) but the series is cheaper because `ln cos x` is analytic: **rung 7** requests `SeriesRequest(ln(cos x), x, 0, order 4)`: reply `-x**2/2 - x**4/12 + O(x**6)`, `leading_coeff = -1/2`, `leading_exp = 2`, rigorous remainder; the exponent tends to `-1/2` and by continuity of `exp` (leaf 5) the limit is `e**(-1/2) = 0.6065307`.
4. Stamps: `SeriesProved` (rigorous) plus independent sampling: `cos(x)**(1/x**2)` is `0.606024` at `x = 0.1`, `0.6065256` at `0.01`, `0.6065306` at `0.001`; the exponent `ln(cos x)/x**2` is `-0.5008356` and `-0.5000083`; the order-4 coefficient `(ln cos x + x**2/2)/x**4` is `-0.0835562` at `0.1` and `-0.0833356` at `0.01` against `-1/12 = -0.0833333`. `LimResult.order = 4`.

## 17.3 Example C — equality marker, failing marker, and `DNE` with witnesses

- **Marker succeeds**: `lim_(x->0) sin(x)/sin(x)`: `call:sin/1 V` -> `Fsin`; `div/2 Fsin =` -> `J`. Verify: `sin x != 0` on `0 < |x| < pi` (interval arithmetic on dyadic subintervals) -> limit `1`, stamp `Sampled` (the identity is exact on the punctured neighbourhood; the *value at the point* is irrelevant to a limit). Without the nonvanishing check the rewrite is refused.
- **Marker fails**: `sin(x)/sin(2*x)`: the operands have different hash-cons ids, no `=`; the `0/0` form goes to the table/series rungs: leading terms `x / (2x)` give `1/2`. Samples: `0.50000025` at `x = 1e-3`, `0.50000000000025` at `1e-6`.
- **Two sides differ**: `lim_(x->0) abs(x)/x` (leaf 20, key `9074b25d`): `call:abs/1 V` -> `Zp` with `PiecewiseL`; rung 9 splits: right `x/x = 1`, left `-x/x = -1`; reunion by leaf 6 fails: result `DNE`, `LimWitness { kind: 0, value_a: -1, value_b: 1 }`, stamp `WitnessPair`, `side_values_kind = [Finite, Finite]`.
- **Two paths differ**: `lim_((x,y)->(0,0)) x*y/(x**2 + y**2)` (leaf 961): along `y = m*x` the quotient is `m*x**2/((1 + m**2) x**2) = m/(1 + m**2)`: `1/2` for `m = 1`, `2/5` for `m = 2`, `-1/2` for `m = -1` (all three checked at `x = 0.1` and `x = 0.001`). Witness pair `(m = 1, m = -1)`: `DNE`, `kind = 1`, rigorous. The **iterated** limit of the same expression is `0` (leaf 972) and is *not* used as evidence of existence.

## 17.4 Example D — `$eval` text: the table path and a limit of an integral with interchange

```vetra
x1 <- $eval("lim_(x->0) (e**x - 1 - x)/x**2");
x2 <- $eval("lim_(n->inf) integral(0..n) (1 - x/n)**n * x**(s-1) dx");   # with s = 2 held as a parameter
```

**`x1`.** Regex lexer (6.6): `KEYWORD(lim) OP(_) OP(() IDENT(x) OP(->) NUMBER(0) OP()) OP(() IDENT(e) OP(**) IDENT(x) OP(-) NUMBER(1) OP(-) IDENT(x) OP()) OP(/) IDENT(x) OP(**) NUMBER(2)`; Pratt parser -> request node (finite point, side `Both`). Canonical key hits the PHF at **leaf 28** (key `b19dbae6`; the duplicate at leaf 393 has the same key and the same result `1/2`: lower ordinal wins, duplicate-agreement test of 18.4). Result `1 / 2`, stamp `Tabulated`; with `stamp_tabulated = 1` also sampled in extended precision: `0.5016708` at `x = 1e-2`, `0.5001667` at `1e-3`, matching `1/2 + x/6 + x**2/24` (`0.50167084` at `1e-2`). **Why extended precision**: plain `f64` evaluation of the same quotient is `0.4999622` at `x = 1e-6` and `-0.6077` at `x = 1e-8` (catastrophic cancellation); `expm1`-based evaluation gives `0.50001667` at `1e-4`. A numeric result is therefore never taken from plain `f64` samples.

**`x2`.** `OfIntegral` request. Exit 1: the integral engine returns `F_n = n**2/((n + 1)(n + 2))` for `s = 2` (and `Gamma(s)` after the limit by the catalog row **leaf 1152**, key `8b7f77fe`, guard `Re s > 0`). Exit 2 cross-check: `0 <= (1 - x/n)**n <= e**(-x)` on `[0, n]`, so `|f_n| <= x**(s-1) e**(-x)`, integrable iff `Re s > 0`: **dominated convergence** holds (`LstCond.interchange = 1`, guard `Re s > 0` recorded), `f_n -> x**(s-1) e**(-x)` pointwise, limit `integral(0..inf) x**(s-1) e**(-x) dx = Gamma(s)`; for `s = 2`: `Gamma(2) = 1`. Both exits agree. Numbers: `F_10 = 100/132 = 0.757576` (Simpson with 2e4 panels gives `0.757576`), `F_1000 = 0.997007`.

## 17.5 Example E — L'Hopital termination guard, converse failure, growth

- **Cycle detector.** `lim_(x->+inf) x / sqrt(x**2 + 1)`: form `inf/inf`; L'Hopital gives `f'/g' = 1 / (x/sqrt(x**2+1)) = sqrt(x**2+1)/x`, whose hash-cons id equals the **reciprocal** of the original quotient: the ring-buffer test trips on the first application, the rung ends `Pass` with the note `cycle`, and rung 3/10 divides by `x` (valid for `x > 0`): `1/sqrt(1 + 1/x**2) -> 1`. Samples: `0.9999995` at `x = 1e3`, `0.9999999999995` at `1e6` (`1 - 1/(2x**2)`). The catalog's own failing case is leaf 209: `sinh/cosh` cycling (`tanh(20) = 1.0` in `f64`; divide by `e**x`).
- **Converse failure.** Leaf 208: `f = x**2 sin(1/x)`, `g = x` at `0`: `f/g = x sin(1/x) -> 0` (`0.000827` at `x = 1e-3`, `-3.5e-7` at `1e-6`) by squeeze, while `f'/g' = 2x sin(1/x) - cos(1/x)` oscillates: `-0.5607`, `0.3875`, `-0.9879` at `x = 1.000e-3`, `1.100e-3`, `1.234e-3`. L'Hopital hypothesis 3 fails -> `Pass` (not `DNE`); the squeeze rung returns `0`.
- **Growth comparison.** `lim_(x->+inf) (e**x + x)**(1/x)`: form `inf**0`; rung 11: `ln(e**x + x)/x`; comparability: `e**x >> x` (class of `ln|f|/ln|g|` is infinite), so `ln(e**x + x) = x + ln(1 + x e**(-x))` and the quotient is `1 + ln(1 + x e**(-x))/x -> 1`; value `e`. Sample: `(e**50 + 50)**(1/50) = 2.718281828459045` (equal to `e` to `f64`).

## 17.6 Example F — Stirling scale, Stolz-Cesaro, and the numeric ladder with honest flagging

- **Stirling**: `lim n! / (sqrt(2*pi*n)*(n/e)**n) = 1` (leaf 247); error term `1 + 1/(12n) + 1/(288n**2)`: at `n = 100` the ratio is `1.000833678` against `1.000833333` (first correction) and `1.000833681` (two corrections).
- **Stolz-Cesaro**: `lim (1**2 + ... + n**2)/n**3`: `b_n = n**3` strictly increasing to `+inf`; difference quotient `n**2/(n**3 - (n-1)**3) = n**2/(3n**2 - 3n + 1) -> 1/3`; at `n = 1000` the sequence is `0.3338335` and the quotient `0.3336669`.
- **Numeric ladder** (catalog row disabled to force rung 17): `a_n = (1 + 1/n)**n`. N0 samples `a_1000 = 2.7169239`, `a_2000 = 2.7176026`; N1 fits error ratio `~ 2` (exponent `p = 1`); N2 Richardson `2*a_2000 - a_1000 = 2.7182812`. Result: `Finite`, `numeric = 2.718281`, interval `[2.718280, 2.718282]` with `err_is_rigorous = 0`, stamp `Extrapolated`: shown as `~2.718281`, **not** folded, **not** offered as `e`. Re-enabling the table gives `Tabulated` `e` (leaf 23) and the extrapolation serves only as a cross-check (true error of the Richardson value `6.2e-7`).

## 17.7 Example G — interchange refused (escaping mass) and a multivariable epsilon-delta certificate

- **Escaping mass.** `lim_(n->inf) integral(0..1) n*e**(-n*x) dx`. Exit 1 gives `1 - e**(-n) -> 1` (`0.99326` at `n = 5`, `0.999999998` at `n = 20`). Exit 2 (DCT) is attempted: pointwise limit is `0` for `x > 0`; any dominating `g` would need `g(x) >= sup_n n e**(-n x) = 1/(e x)` (not integrable at `0`): **no integrable majorant**, `interchange = 4` (unproved), the identity `lim integral = integral lim` is *refused* (it would give `0`); the kernel is routed to rung 16 (`f_n -> delta(x)` weakly on `[0, inf)`, half-mass convention flagged). The plan's value is `1` from exit 1 with `interchange = 0` (none needed), and `E16014` would be raised only if the caller asked for the interchanged form in `strict`.
- **Existence certificate.** `lim_((x,y)->(0,0)) x**2*y/(x**2 + y**2)` (leaf 941): polar substitution gives `r*cos(t)**2*sin(t)`; `|cos**2 t sin t| <= 2/(3*sqrt(3)) = 0.3849`, so `|f| <= 0.3849*r <= r`: take `delta = eps`. `EpsilonCertified`, rigorous. Sampling check: the maximum of `|f|` over 20000 angles on `r = 0.01` is `0.003849 = 0.3849*r`.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16017` (region cap) |
| Stage B tendency + match | `O(region)` table steps + `O(F)` regex lines (`F` = indeterminate/fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16011`, `LstMatchError` |
| Stage C side & region | `O(region)` interval arithmetic + `O(s)` solve calls | region arrays | per request | `E16014` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)` | memo DAG | tasks per request, speculative races | `E16011`, `E16017`, `E16018` |
| Stage E verify | `O(n_points)` extended-precision evaluations or one series/witness check | stamp record | per result | `E16013` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16016` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `limit` | Maxima `limit` | Mathematica `Limit` | mpmath `limit` / `nsum` | **Vetra LST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Exp-log towers | Gruntz algorithm | Gruntz-based | asymptotic series | none | **Hardy-field scale + Gruntz (7.6), certified by independent sampling** |
| Indeterminate forms | rewrite + Gruntz | rewrite + Taylor | series | none | **seven forms detected by tendency algebra; rung choice by cost model (9.2)** |
| L'Hopital | not used | optional | not used | none | **guarded (cycle / swell / depth), derivative plans, never first choice** |
| One-sided / branches | `dir` argument | `plus/minus` | `Direction` | one-sided by sampling | **mandatory side split, sign/branch recorded in `LstCond`** |
| Non-existence | returns an unevaluated limit | `und` | `Indeterminate` | no answer | **`DNE` only with a witness; `Undetermined` otherwise** |
| Multivariable | none | none | `Limit` with path assumptions | none | **path test, polar, epsilon-delta certificate, iterated-limit caution** |
| Limits of integrals / sums | partial | partial | partial | numeric extrapolation | **closed form first, DCT/MCT hypotheses checked, never silent interchange** |
| Numeric fallback | n/a | n/a | n/a | Richardson / Shanks, estimate only | **N0-N6 ladder, extended precision, `err_is_rigorous` flag, never exact** |
| Compile-time planning / caching | none | none | none | none | **phase 5.7, query-cached, EBR plans** |

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives impossible by construction, false negatives only cost fusion (the node still reaches rungs 1-2).
2. **Non-regular constraints** (equal operands, parameter sign, exponent integrality, nonvanishing denominator, `g' != 0`) are checked in *verify*, never encoded as back-references.
3. **A number from sampling or extrapolation is never exact**: `Extrapolated` values are not folded, not used as witnesses, not cached in L1.
4. **`DNE` always has a witness**; failure of L'Hopital, squeeze or a path search is `Pass`, and the fall-through is `Undetermined`.
5. **Sum/product/quotient laws** apply only with finite (resp. nonzero) limits; otherwise the combined expression is kept.
6. **Equivalence `~`** transfers limits of products and ratios, not of differences or exponents (7.9).
7. **Sequence limits from function limits** go one way only (7.13); a sequence `DNE` needs two subsequences.
8. **Iterated limits** equal or different decide nothing about the double limit except that *different* iterated limits refute existence.
9. **Interchange** of limit with integral/sum/derivative needs a stated theorem hypothesis; an unprovable one is `E16014`, never a silent exchange.
10. **Removable singularities** are holes of measure zero: the limit at a hole is the limit of the punctured neighbourhood, independent of the value at the point.
11. **One-sided versus two-sided**: `Both` is stored only with agreeing sides; `x -> inf` radicals differ in sign between `+inf` and `-inf` (leaves 18-19).
12. **`UnsignedInf` versus `+inf`**: complex poles give `UnsignedInf`; real signed infinity requires a side.
13. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
14. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.
15. **`Mode` results are never numeric**; no extrapolation is run on them (7.17).

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog table check** | for every `std`/`infv`/`worked` leaf with concrete constants, the claimed value agrees with extended-precision sampling to `1e-9` relative (or the stated asymptotic rate); failures block the Limit Tree build |
| **Catalog coverage** | each of the 1054 `lim`-shaped leaves has a generated test expression resolving to that leaf; each of the 99 name-shaped leaves resolves by name; each of the 499 rules has a structural test of its positive and its refusal case |
| **Duplicate keys** | the 12 duplicate-key pairs (24 leaves) yield identical result text; lower ordinal wins |
| **Indeterminate forms** | all seven forms (`0/0` 17, `inf - inf` 13, `inf/inf` 11, `inf**0` 9, `1**inf` 9, `0*inf` 8, `0**0` 3 worked rows) reach the stated value by the stated rung and agree with sampling |
| **L'Hopital guard** | the failing rows (leaves 208-211) are refused or cycle-cut; `sinh/cosh` terminates in at most 2 applications; no `Pass` is converted to `DNE` |
| **Side analysis** | `1/x`, `abs(x)/x`, `atan` at `+-inf`, radicals at `+-inf`: both sides computed; `Both` stored only on agreement |
| **DNE certificates** | every `dne` row (43) reproduces a `WitnessPair` or divergence bound from the actual expression; an expression with no witness yields `Undetermined` |
| **Growth / Gruntz** | towers of `exp`/`ln` of depth up to `tower_max` agree with sampling in extended precision; comparability classes order `ln**a < x**b < exp(x**c)` |
| **Series hand-off** | order tracking: the needed order equals the first non-vanishing order; remainder bounds are rigorous when claimed |
| **Multivariable** | path families, polar bounds, homogeneity rule; equal iterated limits never produce existence |
| **Interchange** | DCT/MCT hypotheses accepted/refused on a bank of positive and escaping-mass counterexamples (`n e**(-n x)`); Riemann-sum rewrite equals the integral |
| **Numeric ladder** | N2-N3 meet the tolerance on power-law, alternating and logarithmic error structures; `err_is_rigorous = 1` only on N4; plain `f64` cancellation cases are caught by the cancellation guard |
| **Mode results** | implication lattice (a.s. => probability => distribution) enforced; no numeric value is produced for a `Mode` |
| **Hand-offs** | each peer request/reply round trip is deterministic; a missed deadline skips an optional rung and raises `E16018` for a mandatory one; a peer SHA change invalidates exactly the dependent plans |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly |
| **Async ordering** | results independent of task completion order; races resolve by the fixed rule of 12.6 |
| **Incrementality** | editing one function invalidates only its LST/summary/plan/code (and callers on summary change) |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; per-request planning wall budget 5 ms for table/algebra rungs (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Rule catalog and container: [`limits.md`](./limits.md), [`limit-tree-container.md`](./limit-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md), [`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md), [`derivatives-regex.md`](../grad/derivatives-regex.md), [`derivatives-id-map.md`](../grad/derivatives-id-map.md)
- Peer shadow-tree engines (file names PENDING CONVENTION until written): see the table of section 10

## 18.6 Open items

1. **Request spelling** (`limit`, `$limit`, `lim_(...)`) and the attribute `@lim_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16011..E16018` and the **opcode range** `0x90..0x9F` have no registry entry.
3. **Permanent id map** (`limits-id-map.md`, `limits-regex*.csv`) is specified (6.8) but not generated.
4. **Class heuristic**: the `std/dne/infv/...` split of 5.4 is textual (e.g. a `DNE`-prefixed result is `dne` even in a sub-family), and moves when the generator learns more catalog idioms.
5. **Gruntz scope**: expressions outside the Hardy field (oscillating factors at infinity, `floor`) are only handled by squeeze/sampling; whether to add an oscillation-aware extension (Hardy-field with trigonometric extension) is a scope decision.
6. **Extended-precision type**: the sampling stamp assumes a double-double or arbitrary-precision type on the compile target; the type is not fixed by the repository conventions.
7. **Multivariable non-existence search** (N5) is a heuristic proposer; completeness is not claimed and the result is `Undetermined` when no witness is found.
8. **`tower_max`, `lh_*`, `series_order_max`, budgets and sample parameters** are design targets to be tuned by the benchmark plan.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `limits.md`, SHA-256 `c85053f403d6bccb0ef4daeaa29d480bff32ab8af3495c524e1741d66c723624` (equal to the container's coverage proof, recomputed) |
| Container | `limit-tree-container.md`, SHA-256 `394f94d2cdb5c2d6b65c4cdf1c7abc1e3660ac94373eaba0a65c0eb9816d78a8` |
| Catalog leaves | 1652 (1153 rows + 499 rules), 33 chapters in 11 parts, 81 groups |
| Heuristic classes (section 5.4) | rule 499, std 578, dne 43, infv 58, worked 71, multi 29, complex 49, intsum 91, delta 30, topo 40, prob 54, numml 110 (sum 1652) |
| Row shapes | 1054 `lim`-shaped, 99 name/statement-shaped (sum 1153); 396 at `+-inf`, 138 sequence, 109 one-sided, 144 guarded |
| Indeterminate-tag rows (P05.C02) | `0/0` 17, `inf - inf` 13, `inf/inf` 11, `inf**0` 9, `1**inf` 9, `0*inf` 8, `0**0` 3, other 1 (sum 71) |
| Key32 duplicates | 1640 distinct keys over 1652 leaves; 12 keys occur twice (24 leaves) |
| `RegexSet` capacity check | 1054 flat-matchable leaves vs `max_set_patterns` 4096 -> 1 shard; 99 name-shaped leaves use `name-*`; 499 rules dispatched structurally |
| Permanent-id plan | 33 blocks `0x00..0x20` (one per chapter), 223 blocks free (`0x21..0xFF`) |
| Parser | the leaf rows of the container (ordinal, key, kind, expression, result) parsed by a scratch script in the author's folder, not shipped; the sibling helper `regen.parse` was not used because it targets the `## Part` layout of other catalogs |
| Numeric checks | pure Python 3 `math` only; results quoted in sections 7 and 17 |

The class split is a **heuristic text classification**, not a semantic proof; it exists to make the automatic-vs-bound split explicit and reproducible. Regenerate this record whenever `limits.md` or the container changes (their SHA-256 values are embedded above).
