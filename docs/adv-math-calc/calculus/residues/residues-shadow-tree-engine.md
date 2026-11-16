# RESIDUE SHADOW TREE (`RST`) — AST-ALIGNED SINGULARITY CLASSIFICATION, RESIDUE EVALUATION, CONTOUR-INTEGRAL PLANNING, REGEX-DRIVEN RULE MATCHING & ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Residue Shadow Tree (RST)**. It is the complex-analysis analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md), "GST") and a sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md), "IST"). It is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`RstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a residue, a singularity classification, a contour integral, a winding/zero count, a residue sum or an inversion integral can be requested, **matches** each node against the **Residue Tree** rule catalog ([`residue-tree-container.md`](./residue-tree-container.md), which indexes all 776 entries of [`residues.md`](./residues.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a method ladder (table, singularity classification, simple/order-m/quotient/Laurent/logarithmic-derivative/infinity residue formulas, special-function rows, composite recognition, contour selection with verified lemma guards, sum kernels, argument-principle counting, inversion contours, numeric contour certification) and produces **residue plans** whose every result carries **validity conditions**, **contour data** and a **verification stamp** (numeric contour-integral agreement).
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing `residues.md` with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (complex trapezoid rule on circles, Simpson, direct summation, fixed Talbot); **nothing in this specification was compiled or run** beyond those checks.
- **NOTE**: The route-class column of section 5.4 (`TH`, `RF`, `SP`, ...) is a **group-level binding** derived from the catalog's own group titles, not a semantic proof. Soundness never rests on it: every result is verified (section 8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 979 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `b13f7abb98f9...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::advmath` complex analysis and `$std::math`. Somewhere a **residue** (`residue(f, z, a)`), a **singularity type**, a **closed contour integral** (`contour_integral(f, gamma)`), a **real integral by contour** (requested directly or handed over by the IST), a **sum by residues**, a **zero/pole count** (argument principle, Rouche, Nyquist), a **Laurent coefficient**, or an **inversion integral** (Bromwich, inverse Z, inverse Fourier) is requested (**PENDING CONVENTION**: the request spellings `residue`, `$res`, `contour_integral`, `winding`, `count_zeros` are not yet in the convention documents; the RST treats those call names, `$eval("residue(...)")` and the catalog's own `Res(f, z_0)` / `oint_gamma` / `Ind_gamma` text as request heads, see section 6.7). Evaluating that dynamically (a general-purpose symbolic Laurent expansion or an adaptive complex quadrature at every call) costs search time at run time and can silently return a wrong residue (a missed pole, a wrong order, a branch-cut sign), or a number with no error bar. A **compile-time shadow tree** does the singularity analysis and method search *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a closed form with its conditions, or a contour-quadrature program with an error target.

The defining differences from differentiation and from real integration:

1. **Complex analysis is all-or-nothing on analyticity.** A residue exists only at an *isolated* singularity; a branch point has none (catalog: Hankel `H_n`, `Y_n`, `K_nu` at 0). The RST therefore *classifies before it computes* and refuses (`E16022`) to return a residue where none is defined.
2. **A contour integral is a theorem with side conditions.** The value `2 pi i * sum Res` is only valid when the contour is closed, simple (or its winding numbers are known), avoids the singularities, and the pieces that are *dropped* (arcs at infinity, small arcs) provably vanish (Jordan, estimation/ML lemma, small-arc lemma). The RST carries those conditions as **verified guards** (`GuardProof`), never as comments.
3. **Branch cuts fix the answer.** A keyhole integral differs by a factor `1/(1 - e^(2 pi i a))` depending on the argument convention; the RST records the branch of every multivalued node (`BranchSpec`) and uses one convention per plan.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong residue or contour value** | every result is stamped by a numeric contour integral (trapezoid on a circle, certified winding number, or independent real quadrature) before publish; conditions travel with it (8) |
| 2 | **Fast** | exact `O(1)` perfect-hash table lookup first; regex only for fusion/family/text patterns; method ladder ordered by cost (6, 7, 9) |
| 3 | **Honest about the boundary** | `SingKind` is decided or `Unknown`; `Unknown` never becomes "no singularity"; essential singularities are handled by series only (7.10) |
| 4 | **Low compute** | hash-consed CSE, memoized residue DAG, shared pole sets across call sites, root isolation once per denominator (9) |
| 5 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 6 | **Exhaustive** | every residue-requesting construct class in 5.1 is handled; every one of the 18 catalog chapters is bound in 5.4 |
| 7 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16021..E16028`; budgets on every search loop (7.1 termination guard) |
| 8 | **Deterministic** | node numbering from AST ids, poles sorted by `(re, im, node id)`, deterministic PRNG seeds for spot checks, no completion-order dependence (12.6) |

## 1.3 Where the RST sits

New compile phase **5.9 "Residue Shadow"** (**PENDING CONVENTION**: phase number proposed; the GST occupies 5.5, the IST 5.6, the limits engine 5.9, the series engine 5.8) between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** and runs again after monomorphization for generic functions (one RST per instantiation, like VIR). It **needs the derivative GST** (order-`m-1` derivative of `(z - a)^m f`, logarithmic derivative), the **series engine** (Laurent coefficients), the **limits engine** (singularity type tests) and the **partial-fractions engine** (complex rational decomposition); it is *needed by* the IST (rung 14, contour hand-off) and by the inverse-transform engines (Bromwich, inverse Z, inverse Fourier closed by residues).

| # | Phase (compilation-engine section 1.4) | RST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types (`c64`/`c128` vs real), constants, `$const` values, `$param` ranges |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields read by an analyzed function) |
| 5.5 / 5.6 | GST / IST | peers: derivative hand-offs; IST asks for residues and poles |
| **5.9** | **Residue Shadow (this spec)** | **build RST, classify singularities, match rules, plan contours, verify** |
| 6 | Decorator/macro expansion, monomorphization | re-key RST per instantiation |
| 7 | VIR construction | consumes the plan: emits `res.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on emitted closed forms and contour kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `RES_*` ops and contour-quadrature kernels (12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    RST["Residue Shadow Tree<br/>(SoA, same ids)"]
    RT["Residue Tree<br/>(rule catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Method ladder<br/>(plan + cost model)"]
    PEERS["Peer engines<br/>deriv GST / series / limits / PF / IST / transforms / func-approx"]
    PLAN["ResPlan<br/>(residues + contour + guards + stamp, or contour-quadrature program)"]
    VIR["VIR res.* / Tier-1..3 JIT"]

    SRC --> AST --> RST
    RT <--> RST
    RX <--> RST
    RST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "RST" adds on top of existing pieces

| Existing piece | What it already provides | What the RST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel complex-analysis annotation tree (request kind, centre, contour, singular set) |
| Residue Tree (`residue-tree-container.md`) | rule lookup by head/shape, rule programs, `ResidueEmitter` / `ContourEvaluator` | the **traversal that asks the right question for every node**, singularity classification, the method ladder, contour planning with lemma guards, composition, verification, cross-engine hand-offs |
| IST | contour/residue hand-off decision for real integrals (its 7.14, 10.6) | the **implementation side**: poles, orders, residues, contour data and guard proofs; plus standalone contour planning for requests that originate here |
| Derivative GST / series / limits / PF | derivative plans, Laurent series, limit values, decompositions | typed composition: which one is asked for what, and how its answer is turned into a residue |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **function-shape automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **RST** | Residue Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *analyzed-function* node |
| **Request** | A node asking for a residue-calculus result: kind (`Residue`, `Classify`, `Laurent`, `ContourClosed`, `RealIntegral`, `PrincipalValue`, `Sum`, `ZeroCount`, `Winding`, `Inversion`, `Asymptotic`, ...), variable, centre(s), contour, wish, tolerance |
| **Analyzed region** | The sub-DAG below a request that depends on the complex variable `z`; only these nodes get an `RstNodeHot` record |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `Z/C/A/Q/Pn/R/E/W/G/B/U/D`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `P/Q` with a simple zero of `Q`, `g'/g`, `pi*cot(pi*z)*f(z)`) as one catalog leaf or rule instance |
| **Singular set** | The finite list of singular points of a node inside the request region, each an `RstPoint` with a `SingKind`, order and residue handle |
| **Method ladder** | Fixed cost-ordered list of residue/contour methods (7.1); each rung returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Contour plan (`ContourData`)** | Contour kind, parameters, orientation, pieces, branch convention, and the **guard proofs** that justify dropping arcs |
| **Guard (`GuardProof`)** | A verified side condition: Jordan, estimation lemma, small-arc lemma, large-arc lemma, kernel bound, simple-curve test; `Proved`, `NumericEvidence` or `Failed` |
| **Stamp (`RstStamp`)** | Verification evidence: `ContourChecked`, `WindingChecked`, `SeriesChecked`, `QuadratureChecked`, `Tabulated`, `ProvenNone`, `Unverified` (8.4) |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `RST` annotation arrays, (2) `FunctionResSummary`, (3) one `ResPlan` per request, (4) emitted code (VIR / bytecode / contour kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: RstReqKind : u8 {
    None = 0, Residue = 1, ResiduesAll = 2, Classify = 3, Laurent = 4, ContourClosed = 5, RealIntegral = 6, PrincipalValue = 7,
    Sum = 8, ZeroCount = 9, Winding = 10, Inversion = 11, Asymptotic = 12, Conformal = 13, CauchyCoeff = 14,
    SurfaceResidue = 15      # Riemann-surface / multivariable residue: recognized and routed, section 7.16
}

$enum: SingKind : u8 {
    Holomorphic = 0, Removable = 1, Pole = 2, Essential = 3, BranchPoint = 4, LogBranch = 5,
    Accumulation = 6,          # non-isolated: poles accumulate (tan(1/z) at 0): no Laurent expansion exists
    AtInfinity = 7,            # kind of f(1/w) at w = 0 is stored in infinity_kind
    Unknown = 8                # not decided: never treated as Holomorphic
}

$enum: RstNodeKind : u8 {
    Constant = 0,      # no dependence on the complex variable: factors out
    Analytic = 1,      # depends on z, holomorphic on the whole request region
    Meromorphic = 2,   # depends on z, finitely many poles in the region
    MultiValued = 3,   # ln, z**a (non-integer a), sqrt, asin, acosh: needs a branch convention
    Piecewise = 4,     # abs, re, im, conj, sign, max: NOT analytic: residues undefined, only contour *quadrature* allowed
    Parameter = 5,     # varies with a $param field or requested parameter, not with z
    Discrete = 6,      # integer / index: summation path
    Distribution = 7,  # delta, PV kernel (Sokhotski-Plemelj boundary value)
    Opaque = 8         # foreign / unknown callee without summary
}

$enum: ContourKind : u8 {
    None = 0, Circle = 1, UpperSemi = 2, LowerSemi = 3, Keyhole = 4, Sector = 5, Rectangle = 6, Indented = 7,
    Dogbone = 8, Hankel = 9, Bromwich = 10, Talbot = 11, Square = 12, Annulus = 13, Custom = 14, Slit = 15
}

$enum: RstTechnique : u8 {                       # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, Classify = 2, SimplePole = 3, Quotient = 4, OrderM = 5, Laurent = 6, Composite = 7, LogDerivative = 8,
    AtInfinity = 9, SpecialFunc = 10, PartialFractions = 11, ContourPlan = 12, SumKernel = 13, ArgPrinciple = 14, Inversion = 15,
    Asymptotic = 16, CauchyIntegral = 17, NumericContour = 18, None = 255
}

$enum: BranchConv : u8 { Principal = 0, ArgZeroTwoPi = 1, ArgMinusPiPi = 2, Custom = 3 }       # arg range of the cut used by every multivalued node of a plan
$enum: GuardKind : u8 { Jordan = 0, Estimation = 1, SmallArc = 2, LargeArc = 3, KernelBound = 4, SimpleCurve = 5, NoSingOnContour = 6, Integrable = 7, OrderOfGrowth = 8 }
$enum: GuardStatus : u8 { Proved = 0, NumericEvidence = 1, Failed = 2 }
$enum: RstStampKind : u8 { Unverified = 0, Tabulated = 1, ContourChecked = 2, WindingChecked = 3, SeriesChecked = 4, QuadratureChecked = 5, ProvenNone = 6 }
$enum: ConvKind : u8 { Absolute = 0, Conditional = 1, PrincipalValueOnly = 2, Divergent = 3, Unknown = 4, NotApplicable = 5 }
$enum: RstWish : u8 { Symbolic = 0, Value = 1, Both = 2 }

$enum: RstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, HasPole = 16, HasBranchCut = 32, FromText = 64, Even = 128, Odd = 256,
    Real = 512, Periodic = 1024, Conjugate = 2048, OnContour = 4096, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: RstNodeHot {
    u32 rule;            # Residue Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # RstNodeKind
    u8  match_source;    # RstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # RstFlag bitset
    u8  technique;       # RstTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$enum: RstMatchSource : u8 { None = 0, PhfExact = 1, RegexFusion = 2, RegexText = 3, NamedClass = 4, Structural = 5, UserRule = 6, Handoff = 7, Numeric = 8 }

$struct: RstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 zero_factor;     # node holding the factor (z - a) detected in a denominator
    u32 cofactor_node;   # node holding the holomorphic cofactor g(z) in g(z)/(z - a)**m
    u16 guard_note;      # DomainGuard id from the Residue Tree, if any
    str note;            # human-readable match/ladder trace (--emit=res-trace only)
}

$struct: RstPoint {      # one singular point of the analyzed function
    f64 re; f64 im;      # numeric location (exact form in `loc_expr`)
    u32 loc_expr;        # handle of the exact location (e**(i*pi/4), i*a, k*pi with k symbolic)
    u8  kind;            # SingKind
    u8  infinity_kind;   # SingKind of f(1/w) at w = 0 when kind == AtInfinity
    u16 order;           # pole order m (0 = not a pole)
    u32 residue;         # handle of Res(f, loc): expression, or 0xFFFFFFFF if undefined
    u32 principal_part;  # handle of the principal part (poles) or Laurent negative-power program (essential)
    u8  family;          # 0 isolated point, 1 member of an infinite family loc = base + k*period, k in a symbolic index set
    u32 family_base; u32 family_period;      # exact base and period expressions when family == 1
}

$struct: RstRegion {     # region of validity in the complex plane / parameter space
    $arr[f64] re_lo; $arr[f64] re_hi; $arr[f64] im_lo; $arr[f64] im_hi;       # axis-aligned boxes whose union is the valid parameter region
    $arr[u32] excluded_nodes;       # AST nodes that created each exclusion (diagnostics)
    u8 branch;                      # BranchConv in force
}

$struct: GuardProof {
    u8  kind;            # GuardKind
    u8  status;          # GuardStatus
    u32 bound_expr;      # handle of the explicit bound M(R) * L(R) (estimation lemma) or growth order
    f64 r0;              # radius from which the bound is proved
    f64 witness;         # numeric value of the bound at r0 (evidence)
    u32 rule;            # catalog leaf of the lemma used (Jordan's Lemma, Estimation (ML) Lemma, ...)
}

$struct: ContourData {
    u8  kind;            # ContourKind
    u8  orientation;     # +1 positive, -1 negative
    u8  branch;          # BranchConv
    u8  closes_at_infinity;     # 1: arc radius -> infinity limit taken
    f64 p0; f64 p1; f64 p2; f64 p3;       # kind-specific parameters (radius, half-height, sector angle, indentation radius, shift)
    u32 n_inside;        # number of singular points enclosed (with winding numbers)
    $arr[u32] enclosed;  # indices into RstResult.points
    $arr[i32] winding;   # Ind_gamma of each enclosed point (1 for a positively oriented simple contour)
    $arr[GuardProof] guards;
}

$struct: RstStamp {
    u8  kind;            # RstStampKind
    u8  n_points;        # quadrature nodes used by the check (0 unless a contour check)
    f64 max_abs_err;     # |numeric contour integral / (2 pi i) - claimed value|
    f64 err_estimate;    # |T_2N - T_N| of the trapezoid pair (7.15)
    u64 seed;            # deterministic seed (node id, plan hash) for sampled checks
}

$struct: RstStep {       # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;     # status: 0 applied, 1 reduced, 2 handoff, 3 passed
    u32 child_request;   # request id of the reduced sub-request (or 0)
}

$struct: RstResult {
    $arr[RstPoint] points;          # the singular set of the request region, sorted by (re, im, loc_expr)
    u32 value_expr;                 # closed form of the requested quantity (residue, integral, count, sum) or 0xFFFFFFFF
    f64 value_re; f64 value_im;     # numeric value (NaN when symbolic only)
    f64 err_bound; u8 err_is_rigorous;
    RstRegion region;               # parameter region on which the value holds
    ContourData contour;            # contour used (kind None for pure residue requests)
    u8 conv;                        # ConvKind (real integrals, sums)
    RstStamp stamp;
    $arr[RstStep] trail;            # method trail (deterministic order)
}

$struct: ResPlan {
    u64 plan_hash;                  # content hash of (def, request, wish, tol, rules_sha, O-level)
    u8  req_kind;                   # RstReqKind
    u32 n_results;
    $arr[RstResult] results;        # post-order; the last one answers the request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;
}

$struct: FunctionResSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  singular_class;             # if the function is analyzed as a kernel: SingKind summary (worst case)
    u8  recursive;
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST and IST: all RST arrays are *parallel arrays over region-dense indices* (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region). `RstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `RstResult` records are sparse (one per request plus one per reduced sub-request); `RstPoint` arrays are owned by the result and shared by hash-consed identical sub-requests.

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; assign `node_kind` relative to each request's complex variable; `height`; hash-cons id | per function | RST skeleton, `ExprDag` view |
| B | **Match** | For each analyzed-region node: Residue Tree PHF -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Singular set** | Locate and classify singular points (poles by denominator roots, zeros of special kernels, branch points, essential points, infinity); orders; branch conventions; region of the request | per request | `RstPoint` arrays, `SingKind` |
| D | **Plan** | Method ladder with cost model and budgets (7, 9); contour choice and guard proofs; reduced sub-requests; hand-offs | per request (tasks) | `ResPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): numeric contour integral on a certified circle/contour, winding number, series check, independent real quadrature | per result | stamped `RstResult`s |
| F | **Emit** | Instantiate rule programs through `ResidueEmitter` / `ContourEvaluator` into VIR / bytecode / contour kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` result unless `RstConfig.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

## 4.2 Stage A — iterative post-order traversal

```
visit(root_fn_body):
    stack <- [(root, state=Enter)]
    while stack not empty:
        (n, st) <- pop
        if st == Enter:
            push (n, Exit); push children of n in reverse order as Enter
        else:                                     # Exit: all children classified
            classify(n)                           # node_kind (per active variable), hash-cons id, height = 1 + max(child heights)
            if is_request(n): open_request(n)     # records variable, centre/contour, wish, tolerance; marks its sub-DAG as region
```

- **No recursion** (deep generated expressions cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`: the basis for CSE (9.3), the memoized residue DAG (`ResMemoCache`, container section 10) and the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the catalog's key32, FNV-1a of the whitespace-free expression text): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `sec/csc/cot/sech/csch/coth -> reciprocal of cos/sin/tan/cosh/sinh/tanh` **except** that the catalog rows keyed on `cot`, `csc`, `sec`, `tan` are indexed under *both* spellings (the residue catalog states `cot(z)` and `pi*cot(pi*z)` directly); `1/(z - a)**m` normalised to `pow(sub(z, a), -m)`; associative-commutative operands sorted by hash-cons id; `(z - a)` and `(a - z)` are kept distinct (they differ by a sign that matters for residues).
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `z#k`, so a variable bound by a request is a fresh *bound* variable.
- **Variable sets**: a request names its complex variable `z` (and for `Inversion`, `Sum`, `Asymptotic` also the transform variable `t`/`s`/`n` or large parameter `lambda`). A node is `Analytic`/`Meromorphic`/`MultiValued` if it depends on `z`, `Parameter` if it depends only on other varying symbols, `Constant` otherwise; recomputed per request.
- **Real versus complex typing**: a real-typed integrand `f(x)` of a `RealIntegral` request is *lifted* to `f(z)` by replacing `x` with `z` in a node-by-node copy; the lift is legal only if every node on the way is analytic (a `Piecewise` node such as `abs(x)` makes the lift illegal, unless the integrand is even and the half-line trick applies, 7.11).

## 4.3 Statements and assignments

| Source form | RST handling |
| :--- | :--- |
| `y <- residue(f, z, a);`, `y = ...;`, `e -> y;`, chained `a <- b <- e;` | one definition `y#k := request`; plan result bound to `y#k`; later uses of `y#k` are `Constant` |
| `(r1, r2) <-- (residue(f, z, a), residue(f, z, b))`, `-->` | arity-checked parallel definitions; independent tasks sharing one singular set (CSE) |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `s += residue(...)`, `++ / --` | desugared to `s#k+1 := s#k op request`; `++`/`--` are `Discrete` |
| `+++` cumulative sum | `Discrete` path; a cumulative *residue sum* over a pole list is a `ResiduesAll` request folded by linearity |
| assignment into a place (`a[i] <- residue(...)`) | the request is hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time (closed form or contour quadrature) when its inputs are constants |

## 4.4 Control flow

| Construct | RST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside an analyzed function** | `Piecewise`: not analytic across the predicate boundary; residues are undefined for the glued function; the planner analyzes **each branch separately** on its own domain and refuses (`E16022`) a residue at a point on the boundary |
| `$if` **around** a request | planned once per branch; the runtime picks one |
| `$switch` / `$match` on the analyzed function | arm-wise, as above |
| `$loop`, `$for`, `$while`, for-each containing a request | **loop-invariant** function (hash-cons id independent of loop state): hoisted and planned once; **loop-variant** with the loop variable as a parameter `a` or `n`: planned once as a *parametric* request `Res(f(.; a), z_0(a))`, evaluated per iteration (closed form in `a` if one exists, else a vectorized contour kernel); loop-carried: per-iteration numeric contour only |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges |
| `$yld` generators | planned once; each resume re-evaluates with new parameters |
| `$try / $catch / $finally`, `$defer` | `RstError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time (the plan stores the error) unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition: a transfer function `H(s)` that is the composition of stages is analyzed as one meromorphic function (poles of the product = union, orders add) |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is the analyzed function:
1. *Intrinsic / library function* with a catalog row (`sin`, `Gamma`, `zeta`, `J_0`, `wp`, ...) -> matched by section 6 (`PhfExact` or `NamedClass`).
2. *User function used as a kernel* `residue(f, z, a)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget`, else summarized (`FunctionResSummary`): a body with control flow becomes `Piecewise`, a body with loops/mutation/foreign calls becomes `Opaque`.
3. *Recursive function (SCC)* -> no finite expression: `Numeric` request only (trapezoid contour with the call as the evaluated kernel; the singular set must be supplied by the user or found by the winding-number sweep, 7.14).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@res_rule` (**PENDING CONVENTION**, as `@stop_grad` in the GST), else the numeric contour path flagged `Numeric`, else error `E16021`.

**Classes (`$cls`).** `$param[...]` fields read by an analyzed function are **`Parameter`** nodes: a request depending on them is planned as a parametric request. A pole location that depends on a parameter (`z = i*a`) is a symbolic `loc_expr`; the **region** records where the pole stays in the half-plane the contour encloses (`a > 0` puts `i a` in the upper half-plane), and the plan stores one branch per sign case when the parameter range straddles the boundary. Each `$mtd` gets its own RST/summary keyed by `(impl, method, instantiation)`; a `ClassResSummary` unions the requests of all methods; virtual dispatch uses the concrete summary when devirtualized, otherwise the conservative union. Non-parametric fields are `Constant`.

## 4.6 Equations and implicit constructs

| Construct | RST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Polynomial / characteristic equation roots | root isolation by argument-principle subdivision (7.14) and Newton polish via the solve engine | P04.C02 zero counting, P10 Delves-Lyness |
| Transfer function `H(s)`, `H(z)` in a `$pl` / `$stmac` | pole-residue form (partial fractions with residues); stability = pole half-plane test | P09.C01 transfer function rows |
| Differential/difference equation solved by transform | inversion request to the transform engine, residue closing here | P04.C02, P06.C01 |
| Lagrange inversion / series reversion `w = z/phi(z)` | residue form `[w^n] z^k = (k/n) [z^(n-k)] phi^n` | P04.C01, P04.C02 |
| Mittag-Leffler / Weierstrass / Hadamard expansions | recognized as structural rules; the pole list and residues feed the expansion | P04.C01 |
| Integral equations with Cauchy kernels, Riemann-Hilbert problems | **not planned**: recognized and handed to the solver; only the Cauchy/Plemelj integrals are evaluated here | P06.C01 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the RST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to the request variable | the variable `Z` | `Analytic` | none (class `Z`) |
| other identifier / `self.W` field | constant, or `Parameter` | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | residue linearity; singular set = union | by operands | `Residue Linearity` |
| `a * b` | holomorphic-cofactor extraction; product of two simple poles; Laurent product | by operands | `Quotient Rule for Simple Poles in Products`, `Product of Two Simple Poles at the Same Point` |
| `a / b` | quotient `P/Q`: zeros of `Q` are the candidate poles | `Meromorphic` | `Residue of g/f at a Simple Zero of f`, double/triple zero rows |
| `a ** b` | integer power: pole order arithmetic; non-integer: branch point | `Meromorphic` / `MultiValued` | `Residue at a Pole of Order m`, keyhole rows |
| `a // b`, `a % b`, bit/shift/compare/logical | `Discrete` unless inside a predicate | `Discrete` | none |
| `abs`, `re`, `im`, `conj`, `sign`, `max`, `min`, `floor`, ternary | not analytic | `Piecewise` | section 4.4 |
| `exp`, `sin`, `cos`, `sinh`, `cosh`, `tan`, `cot`, `sec`, `csc`, `tanh`, `coth` | entire or meromorphic with a periodic pole lattice | `Analytic` / `Meromorphic` | rows of P03.C03 (70) |
| `Gamma`, `Beta`, `psi`, `zeta`, `Lambda`, `xi`, theta, `wp`, `J_n`, `I_n` | special-function rows | `Meromorphic` / `Analytic` | P03.C03 special + Bessel/elliptic groups (46) |
| `ln`, `sqrt`, `asin`, `acos`, `atan`, `acosh`, `Y_n`, `K_nu`, `H_n` | branch points: no residue; a cut is chosen | `MultiValued` | P05.C01 keyhole/dogbone rules |
| `f(args)`, `obj.m(args)` | library kernel or user callee | by callee | 4.5, section 6 |
| `x \|> f \|> g` | composition: **change of variables** residue rule | by operands | `Residue Change of Variables` |
| `residue(...)`, `contour_integral(...)`, `$eval("residue ...")`, catalog `Res(...)`/`oint` text | **a request** | request | 6.6, 6.7 |
| `sum(...)`, `prod(...)`, `a[i]` over an index | summation: routed to the **sum-by-residues** path when the summand is meromorphic in the index (7.12) | `Discrete` / request | P05.C02 sums group (36) |
| `A @ B`, `$einsum`, `$eigval` inside the kernel | matrix-valued meromorphic function: resolvent poles = eigenvalues (Riesz projection) | `Meromorphic` (matrix) | P09.C01 |
| `(a, b, c)` tuple | vector-valued kernel (componentwise) | by operands | structural |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as in 4.3-4.5: the RST adds no statement kinds, it only recognizes **where a request sits** and what it depends on. `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.9) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Custom kernels given as strings (transfer functions, characteristic functions) | regex lexer path |
| Foreign snippets (`$translate: true`) | translated to VIR first; the RST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of `residues.md` / the Residue Tree

*Computed*: every one of the 776 leaves (436 rows + 340 rules, 18 chapters in 10 parts) is bound to one **route class** by its chapter and **group title** in the catalog (the groups are the catalog's own headings, so the binding is mechanical, not guessed). Route classes:

- `TH` = theorem / principle rules that act as **guard providers or structural statements** (Cauchy-Goursat, Liouville, Maximum Modulus, Identity, Riemann removable, Casorati-Weierstrass, Picard, Mittag-Leffler, ...): used by verify steps and by the classifier, never returning a value alone.
- `LA` = Laurent/Taylor expansion rows (34): handed to the **series engine** as the reference table; principal parts give residues.
- `RF` = residue-formula rows and rules: rational (30), exponential/trigonometric/hyperbolic (70), at-infinity and logarithmic derivatives (14), plus the six singularity/residue rows of P01.C02 (6): 120.
- `SP` = residues of named special functions: Gamma/Beta/zeta/digamma (28) and Bessel/theta/elliptic (18): 46, reached by regex flat-line plus PHF lookup.
- `CP` = contour-planning leaves: canonical contours (8), branch-cut/slit rows (8), P05.C01 lemma and contour rules (47), P05.C02 integral evaluation rows excluding sums (108): 171.
- `SM` = sums by residues (cot/csc/tan/sec kernels, Abel-Plana, Poisson): 3 + 36 = 39.
- `AP` = argument principle / Rouche / Hurwitz / Jensen / Lagrange inversion / zero counting: 39 + 8 + 8 = 55.
- `TR` = inversion and transforms by residues (Bromwich, inverse Z/Fourier, Hilbert, Kramers-Kronig, Perron, Plemelj): 15 + 41 + 18 = 74.
- `RM` = Riemann-surface, Abelian-differential and multivariable residue rules (43): recognized, routed to section 7.16.
- `AS` = asymptotics (Laplace, Watson, stationary phase, steepest descent, Stokes, singularity analysis) and the advanced table: 4 + 31 + 20 = 55.
- `PH` = physics / engineering / signal / probability rules (35).
- `NU` = numerics (contour quadrature, Talbot, FEAST/Beyn, AAA, vector fitting, ML links) (38).

| branch | chapter | leaves | route classes (count) | how the RST reaches them |
|:---|:---|---:|:---|:---|
| P01.C01 | Core Complex Integration & Residue Theorems | 11 | TH 11 | structural statements: Cauchy theorem/formula, residue theorem, simple/order-m formulas, infinity, Jordan, indentation, argument principle |
| P01.C02 | Residues & Contour Integration Table | 17 | RF 6, CP 8, SM 3 | table rows by PHF; unit-circle, semicircle, Jordan, PV, keyhole, rectangle contours; cot/csc and Bromwich rows |
| P02.C01 | Advanced Complex & Asymptotic Theorems | 5 | TH 5 | Mittag-Leffler, compact-surface residue theorem, steepest descent, stationary phase, Grothendieck (routed to 7.16) |
| P02.C02 | Advanced Residue & Asymptotic Table | 4 | AS 4 | Sokhotski-Plemelj, Stirling, Airy, Darboux rows (7.16) |
| P03.C01 | Core Rules | 50 | TH 50 | theorems, residue calculus rules (linearity, derivative, log-derivative, change of variables, quotient and Laurent-division rules): `Structural` |
| P03.C02 | Laurent and Taylor Expansion Table | 34 | LA 34 | series-engine reference rows; principal-part extraction (rung `Laurent`) |
| P03.C03 | Residues of Standard Functions Table | 160 | RF 114, SP 46 | rung 1 table lookup (`PhfExact` + `RegexFusion`) with a **location-pattern** (`at z = ...`) |
| P04.C01 | Core Rules (argument principle ... Nyquist) | 39 | AP 39 | rung 14 (7.14): counting, Rouche, Hurwitz, Jensen, Lagrange, Mittag-Leffler, Weierstrass/Hadamard products, Routh-Hurwitz, Nyquist |
| P04.C02 | Branch Cuts, Zero Counting, Lagrange Inversion and Inverse Transforms | 39 | CP 8, AP 16, TR 15 | slit contours, polynomial zero counts, Lagrange examples, inverse Laplace/Z rows |
| P05.C01 | Core Rules (contour techniques) | 47 | CP 47 | lemma guards (ML, large/small arc, Jordan sharp/sector) and contour rules (keyhole, sector, rectangle, dogbone, Hankel, indentation, sum kernels) |
| P05.C02 | Contour Integral Evaluation Catalog Table | 144 | CP 108, SM 36 | rung 12 contour planner: trig [0,2pi] 20, rational over R 20, Fourier-type 16, Gaussian/Fresnel/Dirichlet/Frullani 16, keyhole/log 24, hyperbolic/rectangle 12; sums 36 |
| P06.C01 | Core Rules (transforms by residues, PV, Hilbert, KK, Perron) | 41 | TR 41 | rung 15 inversion; Plemelj / Hilbert / Kramers-Kronig structural rules; Perron / circle method (7.16) |
| P06.C02 | Hilbert and Dispersion Pairs Table | 18 | TR 18 | table rows: Hilbert pairs 13, dispersion pairs 5 |
| P07.C01 | Core Rules (Riemann surfaces, Abelian differentials, multivariable) | 43 | RM 43 | section 7.16: recognized, deterministic local formulas (Grothendieck simple zero / monomial, Jacobian residue); global theory refused (`E16021`) |
| P08.C01 | Core Rules (asymptotics) | 31 | AS 31 | rung 16 (7.16): Laplace, Watson, stationary phase, steepest descent, Stirling, coefficient asymptotics |
| P08.C02 | Asymptotic Methods Table | 20 | AS 20 | table rows: Laplace/Watson 7, coefficient asymptotics 6, special functions 7 |
| P09.C01 | Core Rules (physics, engineering, signal, probability) | 35 | PH 35 | propagators, Green's functions, resolvents, Matsubara sums, Nyquist, transfer functions, Kutta-Joukowski, characteristic functions |
| P10.C01 | Core Rules (numerics) | 38 | NU 38 | the **verification and fallback layer** (7.15): trapezoid on circle, Lyness-Moler, Talbot, FEAST/Beyn, AAA, winding counts |
| **total** | 18 chapters in 10 parts | **776** | TH 66, LA 34, RF 120, SP 46, CP 171, SM 39, AP 55, TR 74, RM 43, AS 55, PH 35, NU 38 | |

Reachability: the **436 rows** and the **340 rules** are all reachable either by **automatic matching** (a row has a left-hand expression with explicit location or contour text; 138 of the 160 P03.C03 rows carry an explicit `at z = ...` location pattern *computed*) or through the **intrinsic binding table** (6.7); rules that are theorems (`TH`, `RM` and the theory rules inside `AS`/`AP`) are reached by **guard lookup** (`lookup_guard`) from the verify steps, never by guessing from expression shape.

---

# 6. THE MATCHING ENGINE (RESIDUE TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete` | `O(1)` | no match needed (constant: factored by linearity; discrete: sum path) |
| 2 | **Residue Tree PHF** on canonical key32 (container section 7.1: left-hand text plus the location suffix), then canonical-hash verification (constants `a, b, k, n, m, w` bound as *parameters* of the leaf, not compared by value) | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (zero order, cofactor holomorphy, equality marker) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Library special function head (`Gamma`, `zeta`, `J_n`, `wp`, theta) -> `lookup_name` | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, constant multiple, product, quotient, composition, power, derivative) | `O(1)` | `Structural` |
| 6 | `@res_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (rational -> partial fractions; Laurent needed -> series; type test -> limits; transform-shaped -> transform engine; real integrand -> IST) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric contour ladder (7.15) | `O(N)` evaluations | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16021` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`P/Q'`, `g'/g`, `pi*cot(pi*z)*f(z)`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and the *non-regular* conditions specific to residues (the order of a zero, `Q'(a) != 0`, holomorphy of the cofactor at `a`, `deg Q - deg P >= 2`, integrality of an exponent, that two zeros coincide) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the RST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "res:" request-kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "Z"        # the complex variable
             | "C"        # constant w.r.t. the variable (any)   | "C0" "C1" "C2" "Ci" "Cm1" "Chalf"    # value-specialized constants (Ci = imaginary unit)
             | "A"        # affine in Z: a*Z + b with a a nonzero constant (a zero factor candidate z - z_0)
             | "Q"        # quadratic polynomial in Z
             | "Pn"       # polynomial of degree >= 3 in Z
             | "R"        # rational function of Z (P/Q with polynomial P, Q)
             | "E"        # e**(affine or 1/affine) : exponential class (essential candidate when the exponent has a pole)
             | "W"        # periodic kernel: rational in sin/cos/tan/cot/sinh/cosh/tanh/exp of an affine argument (lattice of poles)
             | "G"        # non-affine inner-function candidate g(Z) (change of variables, logarithmic derivative)
             | "B"        # branch node: ln, non-integer power, sqrt, inverse trig (needs a cut)
             | "P"        # parameter-dependent constant (varies with a $param field)
             | "U"        # unclassified analytic sub-expression
             | "D"        # Discrete (index, predicate, integer)
             | "M"        # matrix-valued sub-expression
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fzf, Fdq, Fcot)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (n = Residue Tree leaf)
```

The class lattice used by verify is `Z < A < Q < Pn < R` (rational tower), `E`, `W`, `B` separate, `G` above all (a `G` node can later be proved `A`/`Q` and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `1/(z**2 + 1)` | `pow/2 Z C2` -> `Q`; `add/2 Q C1` -> `Q`; `div/2 C1 Q` -> `R` -> **simple-pole quotient fusion** (`P/Q'` at roots of `Q`) |
| `z**2/((z - 1)*(z - 1)*(z + 2))` | `sub/2 Z C1` -> `A`; `mul/2 A =` -> **`Fsq`** (double zero); `add/2 Z C2` -> `A`; `mul/2 Fsq A` -> `Q'`-class; `div/2 Q Fden` -> **order-2 pole at 1** |
| `exp(1/z)` | `div/2 C1 Z` -> `Fz1`; `call:exp/1 Fz1` -> **`E` (essential candidate at 0)** |
| `pi*cot(pi*z)/(z**2 + a**2)` | `mul/2 C Z` -> `A`; `call:cot/1 A` -> `W`; `mul/2 C W`; `div/2 Fcot Q` -> **sum-kernel fusion** (`Fcot` = `pi*cot(pi*z)`) |
| `f'(z)/f(z)` with `f = z**5 + 3*z + 1` | `div/2 Fdg G` -> **logarithmic-derivative fusion**, verify numerator `==` derivative of denominator |
| `Gamma(z)*x**(-z)` | `call:Gamma/1 Z` -> `K(Gamma)`; `pow/2 C Z` ...; `mul/2 K E` -> **Mellin-Barnes row** (`Gamma(z)*x**(-z)` at `z = -n`) |
| `sin(z)/z` | `call:sin/1 Z`; `div/2 Fsin Z` -> removable singularity at 0 (limits hand-off confirms finite) |

## 6.4 Compiling the rule automaton (`RstRuleAutomaton`)

At build time the Residue Tree catalog (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[ZAQ]`); `U` accepts any analytic class.
- **Pattern generation from catalog text**: catalog expressions use `z`, `z_0`, `a`, `b`, `n`, `m`, `k`, `w`, `t`, `s`; the generator maps `z` to `Z`, `(z - z_0)`/`(z - a)` to `A`, constants to `C`, `f(z)`/`g(z)` to `U`/`G`, and splits each row into **(function pattern, location pattern)**: the location (`at z = i*a`, `at z = -n`, `at z = k*pi`, `at z = inf`) is matched against the located point of the request, and each parenthesized side condition (`(a > 0)`, `(n >= 1)`, `(k integer)`) becomes a **`DomainGuard`** attached to the leaf. Guards are not part of the regex.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `1/(z**2 + a**2) at z = i*a` beats the generic `1/(z**2 + 1)` row with `a = 1`, which beats the generic quotient fusion.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **zero order** of the denominator at the located point (limits/derivative hand-off), `Q'(a) != 0`, holomorphy of the cofactor, integrality of the exponent, and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 776 leaves against `RegexLimits.max_set_patterns = 4096` -> `ceil(776 / 4096) = 1` shard (partitioned, if the limit is lowered, by route class); the hot set holds only the fusion-trigger transitions (target: tens to low hundreds of patterns). The 160 P03.C03 rows are indexed by (function head, location kind) so that a located request uses a 2-key PHF probe.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the Residue Tree SHA-256 (`b13f7abb...`, section 19).

### Built-in fusion families (each target is a catalog leaf or rule)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / rule (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, U)` | `Residue Linearity` | `C` free of `Z` |
| Simple pole | `div(U, A)`, `div(U, Fprod)` | `Simple Pole Residue Formula` (limit form) | cofactor holomorphic and nonzero at `a` |
| Quotient `P/Q` | `div(R, R)`, `div(U, W)` | `Residue of g/f at a Simple Zero of f` -> `P(a)/Q'(a)` | `Q(a) = 0`, `Q'(a) != 0` |
| Double / triple zero | `div(U, mul(A, =))`, `div(U, pow(A, C2))`, `pow(A, C3)` | double / triple zero rows; `2 g'/f'' - 2 g f'''/(3 f''**2)` | order via limits hand-off |
| Order-m pole | `div(U, pow(A, Cm))` | `Residue at a Pole of Order m (Derivative Form)` | `g` holomorphic at `a` |
| Product with simple pole | `mul(Fpole1, U)` | `Quotient Rule for Simple Poles in Products`: `r * g(a)` | `g` holomorphic |
| Logarithmic derivative | `div(Fdg, G)`, `mul(U, div(Fdg, G))` | `Logarithmic Derivative Residue` (`+m`/`-m`), `Residue of Logarithmic Derivative Product` | numerator = `g'` |
| Derivative | `call:diff(U, Z)` | `Residue of a Derivative` -> `0` | any meromorphic `U` |
| Change of variables | `mul(call:F(G), Fdg)` | `Residue Change of Variables` | `h` nonconstant, `ord_a(h - h(a))` |
| Essential exponential | `call:exp(div(C, A))`, `call:sin/cos(div(C, A))` | `e**(a/z)` rows (Laurent) | exponent has a pole at the point |
| Cot/csc kernel | `mul(Fcotpi, U)`, `mul(Fcscpi, U)` | `Infinite sum ... Res(pi*cot(pi*z)*f(z))` | bound `O(1/z**2)` on the square contours (guard) |
| Trig on unit circle | `W` of `cos(t)`/`sin(t)` with `t` real | `Unit circle trig` row | rational in `cos t, sin t`, no poles on `abs(z) = 1` |
| Rational over R | `div(Pn, Pn)` with real variable | `Rational improper` row | `deg Q >= deg P + 2` |
| Fourier type | `mul(R, call:exp(mul(Ci, L)))` | `Fourier integral` row (Jordan) | `w > 0`, `R -> 0` uniformly |
| Keyhole | `mul(pow(Z, Ca), R)` with `Ca` non-integer | `Keyhole branch-cut` row | `0 < a < order of decay` at both ends |
| Rectangle (`2 pi i` periodic) | `div(call:exp(L), add(C1, call:exp(L)))`, `sech`, `csch` | `Rectangular shift` row | period of kernel in `Im z` matches the shift |
| Gamma/Mellin-Barnes | `mul(call:Gamma(Z), pow(C, neg(Z)))` | Gamma rows at `z = -n` | location pattern `z = -n` |
| Square (equality) | `mul(A, =)` | double-zero fusion instead of two simple poles | hash-cons equality |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST/IST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The RST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= Res|residue|oint|contour|Ind|winding|zeros|poles|inf|PV|P\.V\.
```

The `..` operator is the catalog's bound separator (`int_(0..2*pi)`); `inf` is lexed as a keyword only inside bounds and as the point `z = inf`; `i` is lexed as the imaginary unit **only** when no variable named `i` is in scope (checked by the parser, not the lexer). Grammar of requests in text: `residue(f, z = a)`, `Res(f, z_0)`, `oint_gamma f(z) dz`, `int_(lo..hi) expr dx` with a `by contour` annotation optional, `sum_(n=lo..hi) expr`. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16026`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`RstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to Residue Tree leaves, for leaves that cannot be recognized from shape alone (the theorem/`TH`, `RM`, `PH`, `NU` classes):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `residue`, `Res`, `contour_integral`, `winding`, `count_zeros`, `laurent`, `classify_singularity`, `sum_residues`, `bromwich`, `$res` (**PENDING CONVENTION**) |
| Advanced math | `$std::advmath` complex-analysis, series-approx and calculus-limits libraries |
| Special functions | `$std::math` / `$std::numerics` special-function calls (`Gamma`, `zeta`, Bessel, theta, `wp`) -> P03.C03 rows |
| Physics / signals | `$std::advmath` propagators, Green's functions, transfer functions, `Nyquist`, Matsubara sums -> P09.C01 |
| Numerics | contour-quadrature library calls (`talbot`, `feast`, `beyn`, `aaa`, `vector_fit`, `trapezoid_circle`) -> P10.C01 |
| Linear algebra | `$std::linalg` resolvent / Riesz projection / matrix functions by contour integral -> P09.C01, P10.C01 |

An analyzed function with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../grad/derivatives-regex.md), [`derivatives-id-map.md`](../grad/derivatives-id-map.md)): `residues-regex.csv`, `residues-regex-sets.csv`, `residues-id-map.md`. **These files are not produced by this specification** (design only).

**Permanent ids (design).** `residues.md` has no id column, so the RST allocates ids by the word layout `word32 = bank << 16 | pid` with `bank = 0x0004` for the core catalog (the derivative engine owns `0x0000`; bank table in [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md) 3.2) and `pid = block << 8 | slot`, where **`block` = global chapter index** (the 18 chapters, in catalog order, take blocks `0x00..0x11`) and `slot` = position of the leaf in its chapter, appended **never reused**. The largest chapter (P03.C03, 160 leaves) fits in one 256-slot block, leaving blocks `0x12..0xFF` (238 blocks) for growth. A regex hit carries the permanent id, resolved through the Residue Tree's `pid_to_leaf[]` table.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `loc-*` | location expression of a singular point (`i*a`, `-n`, `k*pi`, `inf`) | location kind | table rows with `at z = ...` |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7) |

---

# 7. THE METHOD LADDER (SINGULARITIES, RESIDUES, CONTOURS)

## 7.1 Order, rung contract and early exit

A request that is not satisfied directly by an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified closed form or value), **Reduced** (a strictly simpler sub-request; recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable".

| # | Rung (`RstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 0 | `Table` — perfect-hash / regex flat match with location (7.2) | function head + location match a row | no |
| 1 | `Linearity` — sum, constant factor, residue of derivative = 0 (7.2) | `add`/`sub`/`mul(C, U)` at the root | no |
| 2 | `Classify` — singularity type of the located point (7.3) | every residue/count request, before any formula | no |
| 3 | `SimplePole` — limit form `lim (z-a) f` (7.4) | classified pole of order 1 | no |
| 4 | `Quotient` — `P(a)/Q'(a)`, double/triple-zero formulas (7.4) | `div(U, U)` with zero of `Q` of order 1..3 | no |
| 5 | `OrderM` — derivative formula via derivative GST (7.5) | pole order `m <= m_deriv_max` (target 3) | yes |
| 6 | `Laurent` — coefficient extraction via series engine, Laurent division (7.6) | any pole with `m > m_deriv_max`, essential points, composite kernels | yes |
| 7 | `Composite` — products, compositions, change of variables, partial-fraction hand-off (7.8) | product/composition roots | yes |
| 8 | `LogDerivative` — `Res(g f'/f) = ord(f) g(a)` (7.7) | numerator = derivative of denominator (fusion) | no |
| 9 | `AtInfinity` — `-Res((1/z**2) f(1/z), 0)`, large-circle integral (7.7) | point `inf` or closure at infinity needed | no |
| 10 | `SpecialFunc` — Gamma/zeta/Bessel/theta/elliptic rows (7.9) | special-function head | no |
| 11 | `PartialFractions` — complex-rational decomposition (7.8) | class `R` with many poles | yes |
| 12 | `ContourPlan` — contour choice, guards, residue sum (7.11) | `RealIntegral`, `PrincipalValue`, `ContourClosed` | yes |
| 13 | `SumKernel` — cot/csc/tan/sec kernels (7.12) | `Sum` request | yes |
| 14 | `ArgPrinciple` — counting, Rouche, Nyquist (7.14) | `ZeroCount`, `Winding` | no |
| 15 | `Inversion` — Bromwich / inverse Z / inverse Fourier closings (7.10b) | `Inversion` | yes |
| 16 | `Asymptotic` — Laplace, Watson, saddle, singularity analysis (7.16) | `Asymptotic` | yes |
| 17 | `CauchyIntegral` — Cauchy formulas, mean value, coefficient by contour (7.13) | `CauchyCoeff`, `Conformal` | yes |
| 18 | `NumericContour` — trapezoid / Talbot / winding quadrature (7.15) | all above `Pass`, or cost model says cheaper | no (always last in the symbolic wish) |

For `RstWish::Value` on a contour request, rung 18 may run **before** rungs 5-13 when the cost model shows a numeric answer to the requested tolerance is cheaper (9.2). For `RstWish::Symbolic` the ladder never silently substitutes a number (`E16021` if nothing applies).

**Reduction measure.** Every `Reduced` step must lower `mu(request) = (pole_count, max_order, node_count)` in lexicographic order. A rung that cannot show a decrease returns `Pass`. This is the *global termination guard*; the ladder runs at most `ladder_budget` rung applications (target default 256 per request) before `E16027`.

## 7.2 Table lookup and linearity (rungs 0-1)

- **Table lookup** is the PHF hit of 6.1 on `(function key, location key)`. The leaf's result program is instantiated with the bound constants; the **leaf's side condition** is evaluated: `Gamma(z) at z = -n` requires `n` a nonnegative integer; `1/(z - a)**m at z = a` with `m = 1` is *not* the `m >= 2` zero row (it re-routes to `Res = 1`).
- **Linearity**: `Res(a f + b g) = a Res f + b Res g` per point; the singular set of a sum is the **union**, and a point that is a pole of `f` and a regular point of `g` takes `g`'s part as `0`. Two poles may **cancel** (`1/z - 1/z`): the planner re-classifies the sum at the point (limits hand-off), never trusts the union.
- **Residue of a derivative** is `0` for any meromorphic `U` (catalog rule): `Res(cos z / sin(z)**2, 0) = 0` is found in one step because `cos z/sin**2 z = -d/dz (1/sin z)`.

## 7.3 Singularity classification (rung 2)

Every singular point `a` of a request function gets `SingKind`, `order`, and (when needed) the principal part. The classification uses **two independent hand-offs** and cross-checks them.

```
classify(f, a):
    1. syntactic pre-test: holomorphic composition? (all nodes analytic at a)               -> Holomorphic
    2. pole-order candidate m from structure: order of zero of denominator (rational / W lattice), minus order of zero of numerator
    3. limits hand-off: L_k = lim_(z->a) (z - a)**k * f(z)  for k = m_cand, m_cand-1, 0 (3 queries, memoized):
         L_0 finite                         -> Removable   (Riemann theorem; residue 0)
         least k with L_k finite and nonzero -> Pole of order k            (pole criterion)
         |f| bounded below by growth faster than any |z-a|**-k, no finite L_k -> Essential or Accumulation candidate
    4. series hand-off (Laurent): infinite negative-power program                         -> Essential (confirmed)
    5. multi-valued node on the path (ln, non-integer power): BranchPoint / LogBranch      -> no residue (E16022 on request)
    6. non-isolated test: infinitely many poles in every punctured disk (tan(1/z), 1/sin(1/z)) -> Accumulation  (no Laurent series)
```

- The test (3) uses the catalog theorems as **guard providers**: Riemann removable singularity (`f(z)(z - z_0) -> 0` suffices), Pole Criterion (`|f| -> inf` iff pole; order is the least `m` with `(z - a)**m f` bounded), Casorati-Weierstrass / Great Picard (essential: dense image, never a finite limit in any direction).
- **Cross-check**: for a pole of order `m` the series hand-off must return exactly `m` negative-power terms with `c_(-m) != 0`; a disagreement returns `Unknown` and the ladder continues with the numeric contour (7.15) rather than choose one answer.
- **At infinity**: the type of `f` at `inf` is the type of `f(1/w)` at `w = 0` (catalog: *Isolated Singularity at Infinity*). A rational `P/Q` has a pole at `inf` of order `deg P - deg Q` if positive, a zero if negative.
- **Pole location**: denominators of class `R` are factored by the solve/factor engines (exact roots when cyclotomic or quadratic, else isolated numeric roots with certified discs by argument-principle subdivision, 7.14). Periodic kernels use their **lattices**: `sin` -> `k*pi`, `cos` -> `(k + 1/2)*pi`, `e**z - 1` -> `2*pi*i*k`, `e**z + 1` -> `i*pi*(2k + 1)`, `tanh`/`coth`/`sech`/`csch` on the imaginary axis; a lattice is one `RstPoint` with `family = 1` and a symbolic index (`k`), not an infinite list.
- **Parametric poles**: a pole `z = i*a` carries the **region** `a > 0` (upper half-plane) or `a < 0`; when the `$param` range straddles the boundary the plan stores two sub-plans.

## 7.4 Simple pole, quotient formula and double/triple zeros (rungs 3-4)

- **Simple pole**: `Res(f, a) = lim (z - a) f(z)` from the limits engine; for a product `r/(z - a) + F` this is `r`.
- **Quotient** `f = P/Q`, `Q(a) = 0`, `Q'(a) != 0`: `Res = P(a)/Q'(a)`. The `Q'(a) != 0` condition is the verify of the fusion; for `Q = prod (z - z_j)`: `Res = P(a)/prod_(j != 0) (a - z_j)`. Example, *checked*: `z**2/(z**4 + 1)` at `a = e^(i pi/4)`: `P(a)/Q'(a) = a**2/(4 a**3) = 1/(4a) =` `0.176777 - 0.176777 i`.
- **Roots of unity rows**: `1/(z**n + 1)` at `z_k = e^(i (2k + 1) pi/n)` -> `-z_k/n`; `1/(z**n - 1)` at `z_k = e^(2 pi i k/n)` -> `z_k/n`. Matched by the location pattern, not by solving.
- **Double zero** of `Q`: `Res(g/f, a) = 2 g'(a)/f''(a) - 2 g(a) f'''(a)/(3 f''(a)**2)`; `Res(1/f, a) = -2 f'''(a)/(3 f''(a)**2)`; **triple zero**: `Res(1/f, a) = (c_4**2 - c_3 c_5)/c_3**3` from the Taylor coefficients `c_k` of `f` at `a` (series hand-off for `c_3, c_4, c_5`). Derivatives come from the derivative GST (hand-off 10.1); the planner asks for `f''` and `f'''` once per zero (memoized).

## 7.5 Order-m pole: derivative formula (rung 5)

`Res(f, a) = (1/(m-1)!) lim_(z->a) d^(m-1)/dz^(m-1) ((z - a)**m f(z))`. The planner:

1. asks the **derivative GST** for the `(m-1)`-th derivative of `h(z) = (z - a)**m f(z)` with the removable factor cancelled **symbolically first** (cancel `(z - a)**m` against the denominator before differentiating; otherwise the limit is `0/0`);
2. evaluates the result at `a` by the limits engine (or by substitution when `h` is holomorphic at `a`, which is the case after cancellation);
3. picks the derivative route only when `m <= m_deriv_max` (target 3). The derivative of a quotient of size `n` grows like `n**(m-1)` in node count, while Laurent division (7.6) is `O(m**2)` coefficient operations: the cost model (9.2) compares the two.

*Checked* (catalog row): `z**2/((z - 1)**2 (z + 2))` at `1`: `d/dz [z**2/(z + 2)] = (2z(z + 2) - z**2)/(z + 2)**2 = 5/9` at `z = 1` (numeric trapezoid residue on `|z - 1| = 0.5`, 64 nodes: `0.5555555555555554`).

## 7.6 Laurent route and essential singularities (rung 6)

`SeriesRequest{want = Laurent, center = a, order = n_terms}` (hand-off 10.4): the series engine returns the coefficient program and the radius of convergence (distance to the nearest *other* singularity: it bounds the contour radius of 7.15). The residue is `c_(-1)`.

- **Laurent division** (catalog rule): for `f = A(z)/B(z)` with `B = b_m (z - a)**m + ...`, compute `1/B` as a power series by long division and multiply by `A`. Example, *checked*: `1/(z - sin z)` at `0`: `z - sin z = z**3/6 - z**5/120 + ...`, `1/(z - sin z) = 6/z**3 + 3/(10 z) + ...`, residue `3/10` (trapezoid residue on `|z| = 1`, 128 nodes: `0.2999999999999999`). `1/(z**2 (e**z - 1))` at `0`: Bernoulli, `B_2/2! = 1/12` (trapezoid `0.0833333333333333`).
- **Essential points** (`e**(a/z)`, `sin(1/z)`, `J_0(1/z)`): there is no pole order; the planner substitutes `w = 1/z`, expands the **entire** outer function in `w` and reads `c_(-1)` as the coefficient of `w**1`: `e**(a/z) -> a`; `e**(1/z)/(1 - z)` in the disc `|z| < 1`: the product of `sum z**(-n)/n!` and `sum z**k` gives `c_(-1) = sum_(m >= 1) 1/m! = e - 1` (trapezoid `|z| = 1/2`, 256 nodes: `1.718281828459046`, `e - 1 = 1.718281828459045`). **Tail rule**: an infinite principal part is truncated only with a **rigorous tail bound** from the series engine (`tail_rigorous = 1`); otherwise the value is `SeriesChecked` at best.
- **Parity shortcut**: if `f` is even or odd about `a` (flag `Even`/`Odd`, from hash-cons symmetry), then `f` even implies `c_(-1) = 0`: `1/(z**2 (z**2 + 1))` and `cos(1/z)` give `0` with no expansion.

## 7.7 Logarithmic derivative and residue at infinity (rungs 8-9)

- **Logarithmic derivative**: `Res(f'/f, a) = +m` (zero of order `m`) or `-m` (pole of order `m`); `Res(g f'/f, a) = ord_a(f) g(a)`. The fusion `div(Fdg, G)` recognises the shape; the **order** `ord_a(f)` is obtained by classification (7.3) of `f` itself. Example (catalog): `zeta'(s)/zeta(s)` at `s = 1` is `-1` (simple pole of `zeta`).
- **Residue at infinity**: `Res(f, inf) = -Res((1/z**2) f(1/z), 0) = -c_(-1)` of the Laurent expansion in `|z| > R`; the integral over a large positively oriented circle is `-2 pi i Res(f, inf)`. The sphere theorem is used as a **consistency invariant**: for a rational `P/Q` the finite residues sum to `lim z P/Q` (which is `lc(P)/lc(Q)` when `deg Q = deg P + 1`, and `0` when `deg Q >= deg P + 2`); a plan whose residues violate this is rejected (`E16023`). *Checked*: `f = z**3/(z**2 + 1) = z - 1/z + ...`: large-circle integral over `2 pi i` is `-1` (trapezoid on `|z| = 5`, 512 nodes: `-0.9999999999999983`), so `Res(f, inf) = +1`.

## 7.8 Composite recognition and partial-fraction hand-off (rung 7, 11)

- **Product with a holomorphic cofactor**: `Res(f g, a) = r g(a)` if `f` has a simple pole of residue `r` and `g` is holomorphic (verify: `g` classified `Holomorphic` at `a`). Two simple poles at the same point: `Res(f g, a) = r_f G(a) + r_g F(a)` with `F, G` the regular parts (catalog rule).
- **Composition**: `Res_(z=a)[f(h(z)) h'(z)] = ord_a(h - h(a)) Res_(w=h(a)) f(w)`; the fusion `mul(call:F(G), Fdg)` verifies `h'` against the derivative GST. A composition **without** the `h'` factor is *not* simplified by this rule; it goes to Laurent.
- **Rational functions with many poles**: `PfRequest` with `field = 1` (complex, linear factors over the splitting field) returns `A_(a,k)/(z - a)**k` terms; `Res(R, a) = A_(a,1)` is read directly and the **sum of residues** is checked against the invariant of 7.7.
- **Equality marker in denominators**: `(z - a)*(z - a)` yields a double zero (`mul/2 A =`), whereas `(z - a)*(z - b)` yields two simple poles; hash-cons equality decides, the regex only routes.

## 7.9 Special-function residues (rung 10)

Reached by regex flat-line (function head + argument shape) then PHF lookup of the located row. The 46 `SP` leaves plus structural rules cover:

| Family | Rows (catalog) | Rule |
| :--- | :--- | :--- |
| Gamma | `Gamma(z)` at `z = -n`: `(-1)**n/n!`; `Gamma(z + a)`, `Gamma(2 z)`, `Gamma(z) Gamma(a - z)`, `Gamma(z)/Gamma(z + a)`, `Gamma(z) x**(-z)` | location `z = -n - shift`; simple pole unless `a - n` hits a pole of the denominator (guard) |
| Beta | `B(z, a)` at `z = -n`: `(-1)**n binom(a - 1, n)` | guard `a` not a nonpositive integer |
| digamma / polygamma | `psi` at `-n`: `-1`; `psi'` at `-n`: `0` | simple / double pole |
| zeta | `zeta` at `1`: `1`; `zeta*Gamma` at `-n`: `B_(n+1)/(n+1)!`; `zeta'/zeta` at zeros: `+m`; explicit-formula rows | log-derivative fusion |
| Bessel / theta / elliptic | `J_n(z)/z**(n+1)` at 0: `1/(2**n n!)`; `wp` at 0: `0`; `wp'` at 0: `0`; Weierstrass `zeta_W` at lattice points: `1` | Laurent table (`LA` rows) |
| Branch-point functions | `Y_n`, `H_n`, `K_nu` at 0 | **no residue**: `E16022`; the planner proposes a cut (Hankel contour) instead |

`1/Gamma(z)` is entire (no poles): the classifier answers `Holomorphic` and every residue request on it returns `0` with stamp `ProvenNone` for the pole set. Numeric constants such as `-2 gamma_E` for `Res(Gamma(z)**2, 0)` come from the catalog row, never from a numeric fit.

## 7.10 Region of validity and branches (shared by all contour rungs)

- A plan's **branch convention** `BranchConv` is chosen once (keyhole: `ArgZeroTwoPi`; semicircle with `ln`: `Principal` on the upper half-plane with the cut down the negative imaginary axis) and **every multivalued node of that plan uses it**; mixing conventions is a plan error (`E16024`).
- Singular points *on* the contour are excluded or indented; poles on the axis give principal values (7.11); a branch point on the contour needs an indentation arc with a **small-arc guard** (`z f(z) -> 0` or `(z - a) f(z) -> 0`).
- Parametric validity (`0 < a < 1`, `a > abs(b)`, `w > 0`) is carried as `RstRegion` and **intersected** across sub-results.

### 7.10b Inversion contours (rung 15)

Bromwich: `f(t) = sum Res(e**(s t) F(s), s_k)` for `t > 0` closing left, valid when `F(s) -> 0` uniformly on the left arc (guard `Jordan`-type with `t > 0`); `F` with a branch cut on the negative real axis adds a **Hankel/branch-cut integral**; `F` with infinitely many poles (`1/(s sinh s)`) is a *family* point and the result is a series with a ratio test. Inverse Z by residues of `F(z) z**(n-1)` inside the circle (causal) or outside (anti-causal). Inverse Fourier closes up/down by the sign of `t`. Round-trip: the forward transform engine ([`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md) etc.) re-transforms the result and must return `F` on the strip (10.5); the numeric stamp uses fixed Talbot (7.15).

## 7.11 Contour-integral planning (rung 12)

The planner receives an integral `I = int f(x) dx` (real bounds) or a closed-contour request and chooses **contour kind, pieces and guards** from the class of the integrand. It owns this decision for requests that originate in the RST; when the request comes from the IST (`ContourOwner = Caller`), the IST's choice is **checked** against the same table and its guards re-verified (10.6).

| Integrand class (flat-line) | Contour (`ContourKind`) | Residue sum | Guards to verify (`GuardKind`) |
| :--- | :--- | :--- | :--- |
| rational in `cos t, sin t` on `[0, 2 pi]` (`W` of real `t`) | `Circle` `abs(z) = 1`, `z = e**(i t)`, `dt = dz/(i z)` | `2 pi i sum_(abs(z_k) < 1) Res` | `NoSingOnContour`; no pole on the unit circle |
| `P/Q` over `(-inf, inf)` | `UpperSemi` (or lower) radius `R -> inf` | `2 pi i sum_(Im z_k > 0) Res` | `Estimation`: `deg Q - deg P >= 2` so arc `<= M(R) pi R -> 0`; `NoSingOnContour` |
| `R(x) e**(i w x)`, `w > 0` | `UpperSemi`; `w < 0` -> `LowerSemi` | `2 pi i sum_(Im > 0) Res(f e**(i w z))` | `Jordan`: `R -> 0` uniformly on the arc |
| `R(x) cos(w x)` or `sin(w x)` | take `Re` / `Im` of the `e**(i w x)` integral | as above | Jordan; **parity** check first (odd integrand over symmetric bounds is `0` before any contour) |
| PV with real simple poles on the axis | `Indented` (small arcs of radius `eps`) | `2 pi i sum_(inside) Res + i pi sum_(on axis) Res` | `SmallArc`: `(z - a) f -> r` gives `i * theta * Res` |
| `x**(a-1) R(x)` on `(0, inf)` | `Keyhole`, cut on `[0, inf)`, `ArgZeroTwoPi`, radii `eps -> 0`, `R -> inf` | `2 pi i sum Res / (1 - e**(2 pi i a))` | `SmallArc` at `0` (`0 < a`), `LargeArc` at `inf` (`a < order of decay`) |
| `ln(x) R(x)` on `(0, inf)` | `Keyhole` with `ln` branch (two logs) or `UpperSemi` with indentation at `0` | sum of Res of `ln(z)**2 R` or `ln z R` | `SmallArc`, `LargeArc` with the extra `ln R` factor |
| `f(x**n)`, `x**(a) f` over a wedge | `Sector` of angle `2 pi/n` | sum inside the sector | `LargeArc`, `SmallArc` |
| `e**(a x)/(1 + e**x)`, `sech`, `csch` kernels | `Rectangle` height equal to the period `2 pi` in `Im z` | `(1 - e**(2 pi i a))` factor | `KernelBound` on the vertical sides (decay of the kernel as `abs(Re z) -> inf`) |
| `e**(-a x**2 + i b x)`, Fresnel `e**(i x**2)` | `Rectangle` (Gaussian shift `Im z = b/(2a)`), `Sector` of angle `pi/4` (Fresnel) | no poles enclosed: value is the other side | `LargeArc` (arc estimate `<= e**(-R**2 sin 2 theta)` integral) |
| `int_(-1..1) g(x)/sqrt(1 - x**2)` type | `Dogbone` around the slit `[-1, 1]` (or the Joukowski substitution `x = (z + 1/z)/2`) | residues outside the slit, plus infinity | `SmallArc` at the endpoints (`abs(f) = O(abs(z - 1)**(-1/2))`), `LargeArc` |
| Gamma, Beta | `Hankel` contour `1/Gamma(z) = (1/(2 pi i)) int_H e**t t**(-z) dt` | analytic continuation | `LargeArc` on the loop |
| inversion integrals | `Bromwich` / `Talbot` (7.10b) | poles of `F(s) e**(s t)` | `Jordan` (left), growth `O(abs(s)**(-k))` |

**Guard verification** (`GuardProof`). Each lemma is an executable check, not a citation:

```
estimation_guard(f, arc_family, L(R)):         # ML lemma: |int_arc f| <= M(R) * L(R)
    M(R)  <- explicit bound of |f| on the arc: from degrees (P/Q: |P| <= sum|c| R**p, |Q| >= |lc| R**q - sum|c| R**(q-1)), from the growth class of E/W kernels, or from limits-engine leading_exp
    prove  M(R) * L(R) -> 0         # leading_exp(M) + leading_exp(L) < 0 via limits hand-off (rigorous), or interval check at R0 and monotonic tail
    record bound_expr, r0, witness = M(r0) * L(r0)           # status Proved; otherwise NumericEvidence (witness only) or Failed
jordan_guard(R(z), w):                          # needs w > 0 symbolically (or case split), R -> 0 uniformly in the closed half-plane
    prove sup_(arg in [0, pi]) |R(R e**(i theta))| -> 0 : for rational R, deg Q > deg P is sufficient and rigorous; else NumericEvidence
small_arc_guard(f, a):                          # (z - a) f(z) -> c uniformly: limits hand-off; gives i*theta*c
```

*Checked*: the rational arc bound of `z**2/(z**4 + 1)`: `|f| <= R**2/(R**4 - 1)` on `abs(z) = R`, arc `<= pi R**3/(R**4 - 1) = 0.031416` at `R = 100`, decreasing like `pi/R`. A guard that is only `NumericEvidence` marks the result `QuadratureChecked`, never `Exact`.

**Principal value and Sokhotski-Plemelj.** `PV int f(x) dx` is a distinct request kind. The identity `lim 1/(x - x_0 +- i eps) = PV 1/(x - x_0) -+ i pi delta(x - x_0)` fixes the sign of the half-residue by the side of the indentation; an *ordinary* improper integral through a pole on the axis is `E16025`. *Checked* (Dirichlet): `Im PV int e**(i z)/z dz = pi`; the numeric stamp `2 Si(2000) = 3.14196`, `|pi - 3.14196| = 3.7e-4 <= 4/2000` (tail bound by one integration by parts).

**Even half-line trick.** `int_(0..inf) f(x) dx = (1/2) int_(-inf..inf) f(x) dx` when `f` is even (flag `Even`, verified by hash-cons symmetry); otherwise the keyhole/log-cut path is used.

## 7.12 Sums by residues (rung 13)

`sum_(n = -inf..inf) f(n) = -sum_(poles z_k of f) Res(pi cot(pi z) f(z), z_k)`; alternating: `-sum Res(pi/sin(pi z) f(z), z_k)`; half-integer shifts with `pi tan(pi z)`, `pi/cos(pi z)`. Steps: (1) classify `f` (poles away from the integers, or *at* integers: then `pi cot(pi z) f(z)` has a **higher-order pole at the integer** and the integer is a pole of the product whose residue uses the Laurent route with `pi cot(pi z) = 1/z - 2 sum zeta(2k) z**(2k-1)`); (2) **kernel bound guard** on the growing squares `C_N` (`abs(Re z), abs(Im z) = N + 1/2`): `abs(pi cot(pi z)) <= C` uniformly (the catalog `Summation Kernel pi*cot(pi*z) Bound`), so the integral over `C_N` is `<= C * (perimeter) * M(N) -> 0` iff `f = O(abs(z)**(-2))`; (3) sum the residues at the poles of `f`. *Checked*: `sum 1/(n**2 + a**2)` with `a = 1`: poles `+-i`, `Res(pi cot(pi z)/(z**2 + 1), i) = pi cot(pi i)/(2 i)`, giving `pi coth(pi) = 3.153348` (direct summation to `|n| <= 2e5`: `3.153338`, difference `1.0e-5 = 2/2e5`, the tail bound).

## 7.13 Cauchy-integral uses, conformal maps and coefficient extraction (rung 17)

- **Cauchy integral formula**: `f^(n)(z_0) = (n!/(2 pi i)) oint f/(z - z_0)**(n+1) dz` is an *evaluator* when `f` is given as a black box (a function that is not symbolically differentiable): by the trapezoid rule on a circle (7.15) it gives derivatives and Taylor/Laurent coefficients with exponential accuracy (`Cauchy Integral Derivatives`, `Taylor Coefficients by FFT (Lyness-Moler)`).
- **Cauchy estimates** `abs(f^(n)(z_0)) <= n! M/R**n` give a rigorous bound for the truncation error (`err_is_rigorous = 1`) once `M = max abs(f)` on the circle is bounded (interval evaluation).
- **Conformal maps**: Joukowski `x = (z + 1/z)/2`, the Schwarz integral and Poisson formulas reduce a boundary-value request to a residue/Cauchy problem; the maps are recognized as `G` fusions and the pole set is transported by `h`.
- **Coefficient extraction**: `[z**n] f = Res(f/z**(n+1), 0)` by rung 6 or by FFT (P10), `Lagrange inversion` `[w**n] z**k = (k/n) [z**(n-k)] phi**n` in residue form.

## 7.14 Argument principle, Rouche, Hurwitz, Nyquist (rung 14)

`(1/(2 pi i)) oint (f'/f) dz = N - P` (zeros minus poles inside, with multiplicity): the integrand is the log-derivative fusion; the winding number of `f(gamma(t))` about `0` is the same integer.

```
count(f, contour):
    1. symbolic: if f is a polynomial / rational with known roots, count roots inside by classification (exact)
    2. Rouche: find g with |g| < |f| on the contour (g = the dominated part): decide by interval/sampled bounds with a Lipschitz margin; then N(f + g) = N(f)
    3. winding: unwrap arg f(gamma(t)) with adaptive step so that |Delta arg| < pi/2 per step; integer = round(total/(2 pi)); certified if the rounding error < 1/4 and the contour passes no zero within the sample margin
    4. no zeros on the contour: min |f| on the contour is bounded away from 0 (guard NoSingOnContour)
```

- **Result**: the count `N - P` plus, for polynomials, the zeros' discs from **subdivision** (split the contour, count again) — certified root isolation used to seed Newton polishing and the pole-location step of 7.3.
- **Hurwitz / Rouche corollaries** (catalog rules) justify limits of counts under locally uniform convergence.
- **Nyquist**: stability of `L(s)/(1 + L(s))` = number of clockwise encirclements of `-1` by `L(D)`, `D` the right-half-plane contour **indented around imaginary-axis poles**, `Z = N + P`; the winding routine of step 3 evaluates `1 + L` on the contour.
- *Checked* (`p(z) = z**5 + 3z + 1`): winding of `p` on `abs(z) = 1` is `1.0000000000000033` (so one zero inside, consistent with Rouche: `abs(3 z) = 3 > abs(z**5 + 1) <= 2`), on `abs(z) = 2` is `4.999999999999999` (five zeros; `abs(z**5) = 32 > 7`); the annulus `1 < abs(z) < 2` holds `4` zeros.

## 7.15 Numeric contour certification and fallback (rung 18 and Stage E)

The **trapezoid rule on a circle** is the engine's single numeric kernel: for `g` analytic in the annulus `r_in < abs(z - c) < r_out`, `T_N(r) = (1/N) sum_(k=0..N-1) g(c + r w^k) * r w^k`, `w = e**(2 pi i/N)`, equals `(1/(2 pi i)) oint g dz` with error `O((r/r_out)**N)` (exponential; catalog `Trapezoid Rule on a Circle (Spectral Accuracy)`). It gives:

- `residue`: `T_N` of `f` on a circle around `a` that **excludes every other singularity** (radius `r = min(0.5 * dist(a, other singularities), 0.5 * radius of convergence)`);
- `Laurent coefficient c_k`: `T_N` of `f(z)/(z - a)**(k+1)`;
- `contour integral value`: `2 pi i T_N` (any closed analytic contour parametrized periodically);
- `winding number`: `T_N` of `f'/f`.

**Error control**: `err_estimate = abs(T_(2N) - T_N)`, doubled until `<= tol` or `N_max` (target `N = 64`, max 4096). *Checked* (exponential convergence, `Res(e**z/z**3, 0) = 1/2`, `r = 1`): error `1.4e-3` at `N = 4`, `2.8e-7` at `N = 8`, `1.3e-16` at `N = 16`.

**Closed contour with an unknown singular set** (opaque kernel): the *winding sweep* subdivides the region into boxes, counts `N - P` per box by 7.14 and descends into boxes with nonzero count; each leaf box of side `<= eps` gets its residue by `T_N` (Delves-Lyness).

**Real integrals and inversion**: the independent check is a *real* quadrature of the original integral by the functional-approximation hand-off (10.7, a different rule family than the contour); inversion uses **fixed Talbot** (`s(theta) = (r theta)(cot theta + i)`, `r = 2M/(5t)`). *Checked*: `L^(-1){1/(s (s + 1))}(1.2)`: Talbot `M = 32` gives `0.69880578809`, closed form `1 - e**(-1.2) = 0.69880578809`.

Numeric results are flagged `Numeric`, carry their `err_estimate`, and `err_is_rigorous = 1` only when a Cauchy estimate with an interval bound proves it.

## 7.16 Asymptotic methods, Riemann surfaces, multivariable and physics rules

- **Asymptotics (`AS`, rung 16)**: Laplace's method, Watson's lemma, stationary phase, steepest descent (saddle `phi'(z_0) = 0`, `sqrt(2 pi/(-lambda phi''(z_0)))`), Stokes lines, Stirling, Darboux / Flajolet-Odlyzko transfer. The RST **locates** saddles and singularities and builds the deformed contour; the **leading coefficient** comes from a formula of the catalog (`Stationary Phase Approximation`, `Method of Steepest Descent`); the stamp is a numeric evaluation of the integral at one large `lambda` against the asymptotic form (relative error `O(1/lambda)` reported, never promoted to exact). Coefficient asymptotics `[z**n] f ~` come from the dominant singularity (series engine for the local expansion).
- **Riemann surfaces and multivariable residues (`RM`)**: the **local, algorithmic** rules are executable: Grothendieck residue at a simple zero (`g/(f_1 ... f_n)` -> `g(a)/det J(a)`), monomial case, Jacobian residue = local multiplicity (Euler-Jacobi), `Res` of a meromorphic 1-form in a local coordinate (a chart change is a composition rule, 7.8), residue theorem on `C_hat` (sum zero, used as the invariant of 7.7), residues of elliptic functions in a period parallelogram (sum zero). **Global theory** (Riemann-Roch, Abel's theorem, period matrices, Serre duality) is *recognized* and answered only as a cited statement with no numeric plan; a request that needs it raises `E16021`.
- **Physics / engineering (`PH`)**: Feynman propagator (`i epsilon` fixes which poles the contour encloses), retarded/advanced Green's functions (poles in the lower/upper half-plane by causality), Matsubara sums (a `Sum` request with `pi cot`-like kernels `1/(e**(beta z) +- 1)`), Breit-Wigner/S-matrix poles, resolvent and Riesz projection (poles = eigenvalues), Kutta-Joukowski and Blasius (residue of the complex velocity). Each is a **structural rule** that fixes the contour and the sign convention and then calls the normal ladder.
- **Transforms by residues (`TR`)**: Hilbert transform by residues, Kramers-Kronig, Plemelj formulae, Perron's formula (a Bromwich-type contour for Dirichlet series), circle method, Rademacher series are **rule-driven contour plans** on top of 7.11; Perron/circle-method requests produce *series with error terms* (`conv = Conditional`), not closed forms.

---

# 8. COMPOSITION, VALIDITY CONDITIONS, BRANCH CUTS & VERIFICATION

## 8.1 Result composition over the tree

| Operation | Rule | Condition carried |
| :--- | :--- | :--- |
| `Res(a f + b g)` | linear per point | region = intersection |
| Sum over the singular set | `2 pi i sum Ind_gamma(z_k) Res(f, z_k)` (catalog residue theorem) | each `Ind` is computed from the contour data (winding), never assumed `1` for non-simple contours |
| Residue of `f(z; a)` in a parameter | symbolic in `a` if pole location and cofactor are symbolic; else one result per `a` | parameter region as `RstRegion` |
| Contour with dropped arcs | `closed integral = real integral + arcs`, arcs `-> 0` by guards | **every dropped piece has a `GuardProof`**; a missing proof makes the result `NumericEvidence` |
| Real/imag parts | `Re/Im` of the complex result | only for real-valued original integrand (checked by the lift in 4.2) |
| Chain of requests | residue sum of `h`, then integral of that closed form | unit conventions (`2 pi i`, `1/(2 pi i)`) normalised once |

## 8.2 Validity regions, singularities, branch cuts

- `RstRegion` stores the parameter boxes on which the closed form holds; excluded points are exactly the parameter values where a pole crosses the contour, collides with another pole (order changes), or leaves the half-plane. **A closed form is never evaluated outside its region** (`RES_REGION_GUARD`, `E16024` at run time).
- **Pole collisions** (`a = b` in `1/((z - a)(z - b))`) are not covered by the generic simple-pole formula: the planner emits the confluent form (double pole) as a **separate branch** and the unified expression only if the limit exists and agrees (verified).
- **Branch cuts**: each `MultiValued` node records its cut; the contour must **not cross** a cut except on a designed keyhole/slit piece, checked geometrically from `ContourData` (pieces) and the cut ray/segment. `ln` carries its branch in `value_expr` (`ln(z)` on `ArgZeroTwoPi` differs from the principal log by `2 pi i` in the lower half-plane).
- **Accumulation points and essential singularities on the contour**: refused (`E16022`).

## 8.3 Conventions

- **Orientation** is stored per contour; a negative orientation multiplies by `-1`.
- **Normalisation**: residues are *per `dz`*; a residue of a differential form in a chart is stated with the chart (the catalog's `Res_(z=a)[f(h(z)) h'(z)]` rule).
- **Constants of the problem** (`pi`, `e`, `gamma_E`, Bernoulli/Euler numbers `B_n, E_n`) come from the catalog rows or the constant tables of `$std::math`; they are never re-derived numerically unless the request is `Numeric`.

## 8.4 Verification stamps (soundness contract)

| Stamp | Evidence | Applies to |
| :--- | :--- | :--- |
| `Tabulated` | PHF row hit with guards satisfied (not published alone for composite answers) | table residues |
| `ContourChecked` | `T_N` on a certified circle agrees with the claimed residue/value to `tol` and `T_2N` agrees with `T_N` | residues, Laurent coefficients, closed contour values |
| `WindingChecked` | integer winding number from unwrapped argument, margin `< 1/4` | zero counts, Rouche, Nyquist |
| `SeriesChecked` | partial sum with rigorous tail bound agrees | infinite principal parts, Perron/circle series |
| `QuadratureChecked` | independent real quadrature (different rule family) of the original real integral or sum agrees to `tol` | real integrals, sums, PV |
| `ProvenNone` | classifier proves no singularity / no residue (entire function, branch point) | negative statements |
| `Unverified` | no check possible | published only with `allow_unverified` |

**Contract**: a closed form is published only with a stamp other than `Unverified`; a stamp is **never upgraded** by later phases; a disagreement beyond `tol` raises `E16023` and the candidate is **discarded** (the ladder continues; the numeric contour rung can still answer). The verification radius and node count are fixed by (node id, plan hash) so the stamp is reproducible.

## 8.5 Branch-sensitive identities

| Identity | Danger | Handling |
| :--- | :--- | :--- |
| `sqrt(z**2) = z` | wrong in the left half-plane | not applied; the planner keeps `(z**2)**(1/2)` as a branch node |
| `ln(z w) = ln z + ln w` | `2 pi i` ambiguity | applied only on a proven argument range |
| `z**a` keyhole factor `1 - e**(2 pi i a)` | convention-dependent | tied to `BranchConv`; the plan stores the convention |
| `1/Gamma` | entire: no residues | `ProvenNone` for poles |
| half-residue on a pole on the axis | sign by side of indentation | `Indented` kind records the side; PV result flagged `PrincipalValueOnly` |

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Shared singular set**: all requests on the same hash-consed function reuse one pole list (a class with ten methods that differ only in the numerator pays one root isolation).
- **Hoisting**: loop-invariant requests (4.4); a residue that is a parametric closed form is lambda-lifted so a loop evaluates only the formula.
- **Fusion across requests**: the residue sum of a rational function is computed once via PF and read per pole.
- **Pole-lattice requests**: `Res(csc, k pi) = (-1)**k` is one symbolic result for the whole family, not a list.
- **Dead-branch elimination**: contour plans for the untaken branch of an `$if` are cached, not executed.

## 9.2 Cost model and method dispatch

Cost units are VIR cost units (as in the IST); *target* weights, to be tuned by the benchmark plan:

| Method | Cost (units) | Notes |
| :--- | :--- | :--- |
| table lookup (PHF) | `1` | exact, `O(1)` |
| simple pole / quotient `P(a)/Q'(a)` | `2 + c_d` (one derivative query, memoized) | `c_d` = derivative-GST hit cost |
| derivative formula, order `m` | `c_d * n**(m-1)` | `n` = node count of `(z - a)**m f`, cancelled first |
| Laurent division, order `m` | `c_s + m**2` | `c_s` = series-engine call |
| PF hand-off | `c_pf(deg)` | once per denominator |
| contour plan (real integral) | `c_roots(deg Q) + p * c_res + guards` | `p` poles inside |
| trapezoid residue / integral | `N * c_eval` | `N = 64` default; `c_eval` from callee summary |
| winding sweep | `boxes * N * c_eval` | bounded by `ladder_budget` |

Dispatch: `Symbolic` wish -> cheapest rung that returns a verified closed form; `Value` wish -> compare `min(symbolic costs)` against `N * c_eval`; for black-box kernels (`Opaque`, `Recursive`) the numeric rung is the only option. Ties are broken by the fixed rule of 12.6. Unit-cost spot decisions: order `m <= 3` and small `n` use the derivative formula; `m >= 4` or a series-friendly kernel (`1/(z - sin z)`, `cot(z)/z**6`) uses Laurent; a rational function with `>= 3` poles uses PF.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consing (4.2) gives common-subexpression identity. Rewrites are **fixed-point-free** (each applies at most once per node: `cancel(z - a)` against a denominator, `pole-order arithmetic`, `exp(a/z)` marker). The simplifier never moves a factor `(z - a)` across the pole it defines before classification has run. Removable singularities (`sin(z)/z`) are *holes*: contour integrals through them are allowed, residue requests return `0` with `Removable`.

---

# 10. CROSS-ENGINE HAND-OFFS

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow one protocol:

```vetra
$struct: RstHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # RstPeer: 0 Deriv, 1 PartialFractions, 2 Limits, 3 Series, 4 Transform, 5 Integral, 6 FuncApprox, 7 Solve, 8 FactorExpand, 9 Matrix
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16028; 0: the rung is simply skipped
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache for the next one. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals (same incremental rule as the GST). Peer sibling engines are written in parallel; their file names follow the `<catalog>-shadow-tree-engine.md` convention.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md) |
| 1 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../limits/limits.md) |
| 3 | Series engine (and sequences for coefficient sequences) | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) |
| 4 | Transform engines | [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md) |
| 5 | Integral engine (IST) | [`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../integral/integrals.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../../math/functional-approx/functional-approx.md) |

## 10.1 Derivative GST (order-`m-1` derivatives, logarithmic derivative, `f'`, `f''`, `f'''`)

```vetra
$struct: DerivRequest { u32 expr; u32 var; u8 order; RstRegion region; u8 want_simplified; u8 complex_var; u64 tc; }
$struct: DerivReply   { u32 deriv; RstRegion domain; u64 plan_hash; u8 status; }       # status: 0 ok, 1 no rule (opaque), 2 non-analytic point set
```

Used for: `d^(m-1)/dz^(m-1) ((z - a)**m f)` (7.5), `Q'(a)`, `f''`, `f'''` of the double/triple-zero formulas (7.4), the numerator test `g' == numerator` of the log-derivative fusion (7.7), and `h'` of the change-of-variables rule (7.8). `complex_var = 1` asks the GST to differentiate a **holomorphic** function with respect to `z` (Wirtinger `d/dz`); a node that is not analytic (`abs`, `conj`) makes the GST return status `2` and the RST classifies the function as `Piecewise` (7.3). The reverse direction (the GST asking the RST): the **Cauchy integral derivative** `f^(n)(z_0) = n!/(2 pi i) oint f/(z - z_0)**(n+1)` is offered as a numerical derivative of black-box analytic functions (7.13).

## 10.2 Series engine (Laurent coefficients, Laurent division, Taylor coefficients of the cofactor)

```vetra
$struct: SeriesRequest { u32 expr; u32 var; f64 center_re; f64 center_im; u8 want; u16 order; f64 tol; RstRegion region; }   # want 0 Taylor, 1 Laurent, 2 asymptotic at infinity, 3 Puiseux leading term
$struct: SeriesReply   { u32 coeff_program; f64 radius; f64 tail_bound; u8 tail_rigorous; u32 leading_coeff; i32 leading_exp; u8 status; }
```

The RST requests `want = Laurent` at a complex centre; the series engine adopted `center_im` (with `point_kind` 3-4 and `point_im`) in its unified `SeriesRequest` ([`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md) 10.3, `center_re` = its `center`). The reply's `radius` is the convergence radius and bounds the verify circle (7.15); `leading_exp < 0` is the pole order (`-leading_exp = m`), cross-checking the limits hand-off (7.3). `want = Taylor` of the holomorphic cofactor gives `g^(m-1)(a)/(m-1)!` as the residue of `g/(z - a)**m` (the Derivative Form). The sequences engine supplies closed forms of coefficients (`F_(n+1)`, Catalan) for the generating-function rows.

## 10.3 Limits engine (singularity type, endpoint behaviour)

```vetra
$struct: LimitRequest { u32 expr; u32 var; u8 point_kind; f64 point_re; f64 point_im; u8 side; u64 tc; }   # point_kind 0 finite real, 1 +inf, 2 -inf, 3 finite complex, 4 complex infinity (modulus -> inf along the ray at `point_re` degrees, side = Radial)
$struct: LimitReply   { u8 kind; u32 value; u32 leading_coeff; i32 leading_exp; u8 rigorous; u8 status; }   # kind 0 finite, 1 infinite, 2 does not exist, 3 oscillating bounded
```

Used for: `lim (z - a)**k f(z)` (7.3 classification), `lim z f(z)` at infinity (7.7), growth `leading_exp` of `M(R)` for the estimation/Jordan guards (7.11), the removable-singularity value, the `(z - a) f -> c` small-arc test, and the sector-wise limit for Phragmen-Lindeloef type bounds. `kind = 2` on every ray means essential or accumulation behaviour (Casorati-Weierstrass), `kind = 1` along every ray means pole. The limits engine adopted `point_kind` 3-4 and the imaginary field (`point_im`) in its `LimitRequest` ([`limits-shadow-tree-engine.md`](../limits/limits-shadow-tree-engine.md) section 14, `LimitRequest`: the wire code 4 carries the ray angle in `point`, side = Radial); real-only requests are unchanged.

## 10.4 Partial-fractions engine

```vetra
$struct: PfRequest { u32 numer; u32 denom; u32 var; u8 field; u8 hermite_first; u8 want; }      # field 1 = complex: linear factors over the splitting field
$struct: PfReply   { u32 rational_num; u32 rational_den; $arr[PfTerm] terms; $arr[u32] residue_coeffs; RstRegion poles_excluded; u8 status; }
```

The RST sends `field = 1`; `terms[k] = A/(z - r)**p` give the **principal parts** directly and `residue_coeffs` the `p = 1` coefficients (= `Res(R, r)`). The decomposition is also the source of the **pole list with orders** for 7.3. Failures (`status != 0`: non-factorable over the coefficient field, degree over `pf_degree_max`) fall to numeric root isolation (7.14) plus the quotient formula per root.

## 10.5 Transform engines (Bromwich, inverse Z, inverse Fourier, round trip)

```vetra
$struct: InversionRequest { u8 kind; u32 F; u32 var; u32 tvar; RstRegion strip; f64 t_hint; u64 tc; }
# kind: 0 InvLaplace, 1 InvZ (causal), 2 InvZ (anti-causal), 3 InvFourier, 4 Hilbert, 5 InvMellin
$struct: InversionReply   { u32 f_expr; RstRegion validity; u8 closing; u8 uses_branch_cut; u8 status; }     # closing: 0 left/inside, 1 right/outside, 2 up, 3 down
```

**Direction 1 (a transform engine asks the RST)**: `L^(-1){F}(t) = sum Res(e**(s t) F(s), s_k)`; the transform engine owns the *table* (rows of `inv-laplace-transforms.md`, `inv-z-transforms.md`, `inv-fourier-transforms.md`), and calls the RST only when its table misses; the RST owns the **closing decision and guards** (7.10b) and returns the sum of residues with the strip of validity. **Direction 2 (the RST asks)**: the forward transform of the answer, for the **round-trip stamp** `F == L{f}` on the strip (cycle guard on `request_id`, depth 2). Poles on the contour edge of the strip (`Re s = c` must lie to the right of all singularities, Bromwich) are checked by classification. Mellin and Hankel engines are asked only for kernels `Gamma(z) x**(-z)` (Mellin-Barnes) and Bessel contours.

## 10.6 Integral engine (IST): who owns the contour decision

The IST's request ([`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md) 10.6) is carried unchanged; the RST adds ownership and guard fields:

```vetra
$struct: ResidueRequest { u32 f; u32 var; u8 contour; u32 param; u8 want; u64 tc; }      # as defined by the IST: contour 0 upper semicircle .. 5 indented (PV); want 0 residue sum, 1 individual
$struct: ResidueReply   { $arr[(f64, f64)] pole_re_im; $arr[u16] order; $arr[u32] residue_expr; u32 inside_sum; u8 status; }
$struct: ContourRequest { ResidueRequest base; u8 owner; u8 want_guards; u8 want_stamp; f64 tol; }     # owner: 0 Caller (IST decided), 1 Rst (RST decides)
$struct: ContourReply   { ResidueReply base; ContourData contour; u32 value_expr; f64 value_re; f64 value_im; RstStamp stamp; u8 status; }
```

- `owner = 0`: the IST has already chosen the contour and proved the arc vanishing; the RST returns poles/orders/residues (`ResidueReply`) and, if `want_guards = 1`, **re-verifies** the IST's guards with `GuardProof` records (a failed guard is returned as `status = 3` and the IST falls back).
- `owner = 1`: the IST hands the whole real integral over (rung 14 `Contour`): the RST plans per 7.11 and returns `ContourReply`. The IST still stamps with an independent real quadrature.
- The **real-integral hand-off in the other direction** (the RST needs an integral): after a contour closes, the straight-line piece is the original integral, but a **Fourier-type or log-weighted piece** (`int_0^inf ln(x)/(x**2 + a**2) dx = pi ln(a)/(2a)`, the real part of the keyhole result) is given to the IST as a `Definite` request only for the **independent numeric check** (stamp `QuadratureChecked`); the symbolic answer is never read back from the IST in the same plan (cycle guard on `request_id`, depth 2). Parity (`odd -> 0`) and even-half-line rules are decided here first.

## 10.7 Functional-approximation tree (numerical quadrature, rational approximation)

```vetra
$struct: QuadRequest { u32 kernel; u8 bounds_kind; f64 lo; f64 hi; u8 dim; f64 tol_abs; f64 tol_rel; u8 regularity; f64 aux; u32 eval_cost_hint; u32 max_evals; u64 seed; }
$struct: QuadReply   { u32 method_leaf; u32 scheme_handle; f64 estimate; f64 error_estimate; u32 evals; u8 rigorous; u8 status; }
$struct: RatApproxRequest { u32 kernel; u8 domain_kind; f64 tol; u16 degree_max; }     # 0 interval, 1 disc, 2 contour samples (AAA / vector fitting inputs)
$struct: RatApproxReply   { $arr[(f64, f64)] poles; $arr[(f64, f64)] residues; f64 max_err; u8 froissart_flag; u8 status; }
```

The functional-approx tree owns the concrete rule choice (Gauss-Legendre/Kronrod, tanh-sinh, Filon, Talbot variants); the RST sets the **error target** from the wish and regularity hints (oscillation frequency `w` for Fourier-type, endpoint singularities), and treats the reply as the **independent check** of a symbolic result. AAA / vector-fitting replies (P10.C01) give *numerical poles and residues* of a black-box kernel; the RST accepts them as **candidates only**: each candidate pole is **verified** by classification (a small circle `T_N` with nonzero residue) and Froissart doublets (pole/zero pairs with tiny residue) are discarded.

## 10.8 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of polynomials / transcendental equations in a box | pole locations (denominator roots), saddle points `phi'(z_0) = 0`, Newton polish of isolated roots |
| Factor/expand engine | factorization over `Q(params)` | denominators for class `R`, multiplicity detection, cyclotomic roots |
| Matrix engine | eigenvalues, resolvents | Riesz projection / spectral projector poles (P09, P10), resolvent traces |

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summary** (`FunctionResSummary`): per function, `depends_on_param` (which `$param`/inputs the singular set and residues depend on) and `singular_class` (worst-case `SingKind` of the function when it is used as a kernel). Summaries are computed bottom-up over the call graph (SCCs reach a fixed point on the monotone `depends_on_param`; a recursive function gets `Opaque`-like numeric treatment).
- **Incrementality**: editing a function invalidates only its RST, summary, plans and code; callers are re-planned only if the summary changes (signature of `singular_class` or `depends_on_param`). A **Residue Tree patch** invalidates exactly the plans recording the patched leaf ordinals; a **peer SHA change** invalidates the plans that recorded that peer's ordinals.
- **Memoization keys**: `(hash-cons id of f, point or contour descriptor, wish, tol, rules_sha)` for plans; `(hash-cons id of f)` for singular sets; `(f, a, order)` for derivative/series hand-offs.

## 11.1 Class-level & `$ppl`-level synthesis

- **Class level**: a `$cls` with a `$param` kernel (a damped oscillator `chi(w; omega_0, gamma)`, a propagator `G(k; m)`) gets a `ClassResSummary` whose symbolic poles are functions of the fields (`w = +-sqrt(omega_0**2 - gamma**2/4) - i gamma/2`); methods requesting `sum of residues` reuse the pole expressions; a method that *changes* a field kills the cached plan only if the field appears in the summary's `depends_on_param`.
- **Pipeline level (`$pl` / `$ppl`)**: a pipeline whose stages are linear time-invariant filters is analyzed as the product of transfer functions: the pole multiset is the union (orders add on coincidence), the residue form is the PF of the product; a pipeline with feedback is analyzed through `1 + L(s)` (Nyquist, 7.14). Stage-local requests stay stage-local; nothing crosses a state transition of a `$stmac`.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `rst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `rst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `rst_singular` | `(request_id)` | matched function | no |
| `rst_rung[k]` | `(request_id, technique, attempt)` | singular set; sub-request results | no |
| `rst_handoff[e]` | `RstHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `rst_guard` | `(contour_id, guard_kind)` | limits hand-offs | no |
| `rst_verify` | `(result_id)` | closed form; contour quadrature | no |
| `rst_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `rst_plan` | `(def_id, request, wish, tol, O)` | verified results | no |
| `rst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `OrderM` and `Laurent` on a pole of order 3) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache. The **trapezoid verification** of one result runs as `N` independent evaluation lanes (vectorizable, section 12.5).

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per Residue Tree SHA |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16027` with `queue_full` detail), never unbounded growth. Hand-off tasks use their own bounded ring per peer.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, Residue Tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic trapezoid contour (N = 64)** while the symbolic plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `RES_*` opcode group (PENDING CONVENTION: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`, the GST proposes `0x70..0x7F`, the IST `0x80..0x8F`; the limits engine proposes `0x90..0x9F`, the series engine `0xA0..0xAF`; this spec proposes `0xB0..0xBF` for `RES_EVAL_CLOSED`, `RES_POLE_SET`, `RES_ORDER`, `RES_LAURENT`, `RES_CONTOUR_TRAP`, `RES_TALBOT`, `RES_WINDING`, `RES_GUARD`, `RES_REGION_GUARD`, `RES_BRANCH`).
- **Tier-2**: stencils for `RES_CONTOUR_TRAP` (complex `exp`/mul kernel per node, copy-and-patch) and `RES_EVAL_CLOSED`.
- **Tier-3**: closed forms enter the sea-of-nodes graph; the `N` contour nodes are a **vectorized complex map-reduce** (SIMD over nodes, parallel over parameter vectors); the unit-circle nodes `e**(2 pi i k/N)` are precomputed constants.
- **Deopt**: a guard on region membership (`RES_REGION_GUARD`, e.g. `a > 0`) that fails raises `$deopt` to Tier-1, which evaluates the other branch plan or the contour fallback; the plan is re-specialized in the background.

## 12.6 Determinism

RST node numbering is the AST id; region dense indices are assigned in post-order; the singular set is emitted **sorted by `(re, im, loc_expr id)`**; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `RstTechnique` value among *verified* results, then smallest expression node count, then hash-cons id), never by completion order; verify circles and node counts are a pure function of (node id, plan hash). A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, CONTOUR KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params) -> value` (closed form, evaluated) or a contour kernel; for `Symbolic` wishes also the expression handle and the singular set | region guard (`RES_REGION_GUARD`); errors `E16022`/`E16024` on violation |
| Integral engine (IST) | `ContourReply` (10.6): contour data, guard proofs, value | `GuardProof.status` is never upgraded |
| Transform engines | `InversionReply` with the strip of validity | round trip stamped |
| Derivative GST | Cauchy-integral derivative kernel for black-box analytic functions | `err_estimate` stated |
| Symbolic algebra / simplifier | expression handle + region + branch convention + stamp | stamp never upgraded |
| Control / signal libraries | pole-residue forms, Nyquist counts | pole half-plane sign convention stated |
| Documentation / query tooling | the method trail (`--emit=res-trace`) | deterministic order |

## 13.2 VIR `res.*` group (PENDING CONVENTION)

`res.eval_closed`, `res.pole_set` (materialize the sorted singular set), `res.order`, `res.laurent` (coefficient program), `res.contour_trap` (N-point trapezoid on a circle), `res.talbot` (fixed Talbot nodes), `res.winding` (argument-unwrapping accumulator), `res.guard` (precondition check of a lemma with its witness), `res.region_guard`, `res.branch` (apply the plan's branch convention). Same `PENDING CONVENTION` status as the GST's `grad.*` and the IST's `integ.*` groups.

---

# 14. PUBLIC API (`$std::tree::residue::shadow`)

```vetra
$struct: RstConfig {
    u8  allow_unverified;           # 0 default: Unverified results are never published
    u8  allow_numeric_fallback;     # 1 default
    u16 ladder_budget;              # 256
    u8  m_deriv_max;                # 3: derivative formula up to this pole order
    u16 trap_nodes;                 # 64: default trapezoid nodes; doubled until err_estimate <= tol
    u16 trap_nodes_max;             # 4096
    f64 default_tol_rel;            # 1e-10 symbolic cross-check
    u32 inline_budget;
    u32 max_eval_text_bytes;
    u8  strict;                     # 1: unproved guard in plan = E16024 at plan time
    u8  verify_circle_ratio_num;    # 1 and 2: circle radius r = (1/2) * distance to nearest other singularity
    u32 handoff_deadline_ticks;
}

$struct: RstStats { u64 nodes_total; u64 nodes_matched_phf; u64 nodes_matched_regex; u64 plans_built; u64 handoffs; u64 verify_fail; u64 numeric_fallbacks; }

$obj: ResidueShadowTree {
    $fn:"node_count"($self_ref) -> u32;
    $fn:"hot"($self_ref, u32 node) -> RstNodeHot;
    $fn:"singular_set"($self_ref, u32 request) -> $arr[RstPoint];
}

$obj: RstBuilder {
    $fn:"build"($self_ref, &$ast_arena arena, u32 fn_root, RstConfig cfg) -> $handle[ResidueShadowTree];
}

$obj: RstPlanner {
    $fn:"plan"($self_ref, &ResidueShadowTree t, u32 request, RstWish wish, f64 tol, u64 tc) -> $handle[Result[ResPlan, RstError]];
    $fn:"classify"($self_ref, &ResidueShadowTree t, u32 expr, u32 var, f64 re, f64 im) -> Result[RstPoint, RstError];
    $fn:"contour_for"($self_ref, &ResidueShadowTree t, u32 request) -> Result[ContourData, RstError];
}

$obj: RstEmitter {
    $fn:"emit"($self_ref, &ResPlan p, u8 target) -> Result[u64, RstError];       # VIR / bytecode handle
}

$obj: RstAsyncService {
    $fn:"eval_plan"($self_ref, str text, RstWish wish, f64 tol, u64 tc) -> $handle[Result[ResPlan, RstError]];     # $eval path (6.6)
    $fn:"residue"($self_ref, u32 expr, u32 var, f64 re, f64 im, u64 tc) -> $handle[Result[RstResult, RstError]];
    $fn:"contour"($self_ref, ContourRequest req, u64 tc) -> $handle[Result[ContourReply, RstError]];            # peer entry used by the IST (10.6)
    $fn:"invert"($self_ref, InversionRequest req, u64 tc) -> $handle[Result[InversionReply, RstError]];         # peer entry used by the transform engines (10.5)
    $fn:"count_zeros"($self_ref, u32 expr, ContourData c, u64 tc) -> $handle[Result[i32, RstError]];
}

$obj: ResPlanGuard {                      # RAII epoch pin for an in-flight evaluation (12.4)
    $fn:"pin"($self_ref, u64 plan_hash) -> u32;
    $fn:"unpin"($self_ref) -> void;
}
```

`$obj: RstRuleAutomaton` (6.4) exposes `match_line(str line) -> $arr[u32]` and `lookup_name(str name) -> u32` (internal, not stable API).

---

# 15. FORMAL STATE MACHINE (`$stmac`): `rst_request_lifecycle_fsm`

```vetra
$struct: $state_rst_unseen        { $id: 0; u64 def_id; }
$struct: $state_rst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_rst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_rst_singular      { $id: 3; u32 requests; u32 points_found; }
$struct: $state_rst_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_rst_awaiting      { $id: 5; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_rst_guarding      { $id: 6; u32 contour_id; u8 guard_kind; }
$struct: $state_rst_verifying     { $id: 7; u32 result_id; u8 stamp_kind; }
$struct: $state_rst_planned       { $id: 8; u32 n_results; u64 cost_estimate; }
$struct: $state_rst_emitted       { $id: 9; u64 plan_hash; }
$struct: $state_rst_stale         { $id: 10; u64 old_plan_hash; u32 pins; }
$struct: $state_rst_failed        { $id: 11; str error_code; u32 node; }

$stmac: ($name <- "rst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_rst_unseen;

    $transition: ($from <- &$state_rst_unseen,      $to <- &$state_rst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_rst_classifying; }
    $transition: ($from <- &$state_rst_classifying, $to <- &$state_rst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_rst_matching; }
    $transition: ($from <- &$state_rst_matching,    $to <- &$state_rst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_rst_matching; }
    $transition: ($from <- &$state_rst_matching,    $to <- &$state_rst_singular,    $guard <- (all_levels_matched == true))     { $current_state <- &$state_rst_singular; }
    $transition: ($from <- &$state_rst_singular,    $to <- &$state_rst_planning,    $guard <- (singular_set_done == true))      { $current_state <- &$state_rst_planning; }
    $transition: ($from <- &$state_rst_planning,    $to <- &$state_rst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_rst_planning; }
    $transition: ($from <- &$state_rst_planning,    $to <- &$state_rst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_rst_awaiting; }
    $transition: ($from <- &$state_rst_awaiting,    $to <- &$state_rst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_rst_planning; }
    $transition: ($from <- &$state_rst_planning,    $to <- &$state_rst_guarding,    $guard <- (contour_chosen == true))         { $current_state <- &$state_rst_guarding; }
    $transition: ($from <- &$state_rst_guarding,    $to <- &$state_rst_planning,    $guard <- (guard_failed == true))           { $current_state <- &$state_rst_planning; }
    $transition: ($from <- &$state_rst_guarding,    $to <- &$state_rst_verifying,   $guard <- (all_guards_proved == true))      { $current_state <- &$state_rst_verifying; }
    $transition: ($from <- &$state_rst_planning,    $to <- &$state_rst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_rst_verifying; }
    $transition: ($from <- &$state_rst_verifying,   $to <- &$state_rst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_rst_planning; }
    $transition: ($from <- &$state_rst_verifying,   $to <- &$state_rst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_rst_planned; }
    $transition: ($from <- &$state_rst_planning,    $to <- &$state_rst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_rst_failed; }
    $transition: ($from <- &$state_rst_planned,     $to <- &$state_rst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_rst_emitted; }
    $transition: ($from <- &$state_rst_emitted,     $to <- &$state_rst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_rst_stale; }
    $transition: ($from <- &$state_rst_stale,       $to <- &$state_rst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_rst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8331..E8338` ([`residue-tree-container.md`](./residue-tree-container.md) section 13: `ResidueRuleNotFound` E8331, `ResidueDomainViolation` E8332, `ResidueCatalogCorruptError` E8338) are *tree-lookup* errors and are carried unchanged inside `RstError` details; regex `E9290..E9299` (carried inside `RstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails. The RST's own errors use the assigned block **`E16021..E16028`**; the range `E16029..E16030` is **left unused** for later RST extensions (the next engine block starts at `E16031`).

> **PENDING CONVENTION**: `RstError` -> `E16021..E16028` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16021..E16028")
$enum: RstError : u16 {
    RstNoMethod,            # E16021: ladder exhausted / Opaque kernel without @res_rule / global Riemann-surface theory requested / essential principal part with no rigorous tail and numeric disabled
    RstNoResidue,           # E16022: residue requested at a non-isolated or branch singularity, on a non-analytic (Piecewise) function, or a branch cut crossed by the contour
    RstVerifyFailed,        # E16023: every candidate failed its stamp (numeric contour disagrees); or the sum-of-residues invariant of 7.7 is violated
    RstDomainViolation,     # E16024: result evaluated outside its region, a required guard (Jordan, estimation, small arc, kernel bound) is Failed in strict mode, or mixed branch conventions in one plan
    RstConvergence,         # E16025: arc does not vanish / integral diverges / ordinary improper integral through a pole on the axis (PV needed) / sum kernel bound O(1/z**2) not met
    RstTextError,           # E16026: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    RstBudgetExceeded,      # E16027: ladder budget, wall-time budget, build-queue backpressure, trapezoid node cap or winding-sweep box cap exceeded
    RstHandoffFailed        # E16028: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: RstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }       # rung = RstTechnique where the failure occurred (255 = n/a)
$struct: RstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| Symbolic wish, `Unknown` singularity or opaque kernel with no numeric path | `E16021` |
| `Res(Y_0, 0)`, `Res(K_nu, 0)`, `Res(ln z, 0)`, `Res(tan(1/z), 0)` | `E16022` (branch / accumulation) |
| `Res(abs(z)/z**2, 0)` (not analytic) | `E16022` |
| Numeric `T_2N` disagrees with the claimed residue beyond `tol` | `E16023`; candidate discarded, ladder continues first |
| Plan used with `a = -1` where the region says `a > 0` | `E16024` (`RES_REGION_GUARD`) |
| Keyhole with `a = 1.5` for `x**(a-1)/(1 + x)` (arc at infinity does not vanish) | `E16025` |
| `int_(-inf..inf) 1/x dx` requested as ordinary integral | `E16025` (the PV request returns `0`) |
| `sum 1/n` through the cot kernel (`f` not `O(1/z**2)`) | `E16025` |
| `$eval` text too long / un-lexable | `E16026` |
| 256 rung applications used without a verified result | `E16027` (numeric fallback still available) |
| Mandatory limits query for the pole-order test timed out | `E16028` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { RstReqKind, SingKind, RstNodeKind, ContourKind, RstTechnique, BranchConv, GuardKind, GuardStatus, RstStampKind, ConvKind, RstWish, RstFlag, RstMatchSource, RstError },
    $struct: { RstNodeHot, RstNodeCold, RstPoint, RstRegion, GuardProof, ContourData, RstStamp, RstStep, RstResult, ResPlan, FunctionResSummary, RstConfig, RstStats,
               RstHandoff, DerivRequest, DerivReply, SeriesRequest, SeriesReply, LimitRequest, LimitReply, PfRequest, PfTerm, PfReply,
               InversionRequest, InversionReply, ResidueRequest, ResidueReply, ContourRequest, ContourReply, QuadRequest, QuadReply, RatApproxRequest, RatApproxReply,
               RstErrorDetail, RstMatchError,
               $state_rst_unseen, $state_rst_classifying, $state_rst_matching, $state_rst_singular, $state_rst_planning, $state_rst_awaiting,
               $state_rst_guarding, $state_rst_verifying, $state_rst_planned, $state_rst_emitted, $state_rst_stale, $state_rst_failed },
    $obj:    { RstRuleAutomaton, ResidueShadowTree, RstBuilder, RstPlanner, RstEmitter, RstAsyncService, ResPlanGuard },
    $stmac:  { rst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (complex trapezoid rule on circles with 64-512 nodes, Simpson with up to 8e5 panels, direct summation, fixed Talbot with `M = 32`); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — a class with a `$param` field: Fourier-type integral by the upper semicircle, parametric pole, Jordan guard

```vetra
$cls: "LorentzKernel" {
    $field: $param[float64] a;                      # width; range a > 0
    $field: $param[float64] w;                      # frequency

    $mtd:"spectrum"($self_ref) -> f64 { $ret integrate(cos(self.w * x) / (x**2 + self.a**2), x, -$inf, $inf); }
    $mtd:"pole_res"($self_ref) -> c128 { $ret residue(exp(1i * self.w * z) / (z**2 + self.a**2), z, 1i * self.a); }
}
```

| id | request / flat line | class | method / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `pow/2 Z C2` -> `Q`; `add/2 Q P2` (`P2` = `a**2`, `Parameter`) -> `Q`; `div/2 Ei Q` | `R`-times-`E` | Fourier-type fusion (`mul(R, call:exp(mul(Ci, L)))`) | `RegexFusion` | — |
| 2 | classify `1/(z**2 + a**2)`: roots `+-i a`, simple (cyclotomic quadratic, exact) | `Pole` order 1 | location `z = i a` with region `a > 0` (upper half-plane) | `Structural` | — |
| 3 | `Res(e**(i w z)/(z**2 + a**2), i a)`: quotient fusion `P(a)/Q'(a) = e**(-a w)/(2 i a)` | `K(row)` | catalog row `e**(i*w*z)/(z**2 + a**2) at z = i*a (a > 0)` | `PhfExact` | `Tabulated` |
| 4 | contour: `UpperSemi`, guard `Jordan` (`R(z) = 1/(z**2 + a**2) -> 0` uniformly, `w > 0` from the region) and `Estimation` (`deg Q - deg P = 2`) | — | rung 12 | `Structural` | — |
| 5 | value `2 pi i * e**(-a w)/(2 i a) = pi e**(-a w)/a` | — | real part of the contour value (`cos` = `Re e**(i w x)`) | — | `QuadratureChecked` |

With `a = 2`, `w = 1.5`: residue `e**(-3)/(4 i) =` **`-0.012446767 i`** (trapezoid on `abs(z - 2 i) = 0.5`, 64 nodes: `-0.012446767092 i`, error `3e-18`); value `pi e**(-3)/2 =` **0.07820534411** (Simpson on `[-4000, 4000]`, 8e5 panels: `0.07820530845`, difference `3.6e-8`, consistent with the truncated oscillatory tail). Region `a > 0`, `w > 0`; for `w < 0` the plan carries a second branch (`LowerSemi`, `pi e**(a w)/a`); `E16024` if evaluated at `a <= 0` and the `$param` range does not prove `a > 0`.

## 17.2 Example B — composite recognition: quotient fusion `P/Q'` on a roots-of-unity denominator, residue sum for a real integral

`integrate(x**2 / (x**4 + 1), x, -$inf, $inf)` (request from the IST with `owner = Rst`).

| id | flat line | class | note |
| :-: | :--- | :--- | :--- |
| 1 | `pow/2 Z C2` -> `Q`; `pow/2 Z C4` -> `Pn`; `add/2 Pn C1` -> `Pn` (denominator) | `Pn` | quartic, roots `z_k = e^(i (2k+1) pi/4)` (cyclotomic: exact) |
| 2 | `div/2 Q Pn` | `Fdq` | fusion candidate: quotient `P/Q'` |
| 3 | verify: `Q'(z_k) = 4 z_k**3 != 0` for all four roots (derivative GST) | `K(Res of g/f at simple zero)` | simple poles; roots of unity row `1/(z**n + 1)` gives the same by `-z_k/n` after `P = z**2` |
| 4 | contour: `UpperSemi`; guard `Estimation`: `deg Q - deg P = 2` and `abs(f) <= R**2/(R**4 - 1)` on `abs(z) = R` | — | arc `<= 0.031416` at `R = 100` (decreases as `pi/R`) |
| 5 | poles with `Im > 0`: `e^(i pi/4)`, `e^(3 i pi/4)` | — | residues `1/(4 z_k)` |

Residue at `e^(i pi/4)`: `1/(4 z) = e^(-i pi/4)/4 =` **`0.176777 - 0.176777 i`** (trapezoid on `abs(z - z_1) = 0.3`: `0.1767766953 - 0.1767766953 i`). Sum: `2 pi i (1/(4 z_1) + 1/(4 z_2)) =` **2.221441469** `= pi/sqrt(2)` (Simpson on `[-3000, 3000]`: `2.220775`, tail-limited). The sum-of-residues invariant of 7.7 holds: all four residues sum to `0` (since `deg Q = deg P + 2`). Cost: one derivative-GST query for `Q'`, no PF call (the quotient fusion pre-empts rung 11). Stamp `ContourChecked` on the residue and `QuadratureChecked` on the integral.

## 17.3 Example C — equality marker (double pole) and the failing-marker case

`residue(z**2/((z - 1)*(z - 1)*(z + 2)), z, 1)`: lines `sub/2 Z C1` -> `A`, then `mul/2 A =`. The pattern `^mul/2 A =$` (no back-reference) selects the **double-zero** fusion (`Fsq`) instead of two simple poles; verify confirms hash-cons equality of the operands. The rung is `OrderM` with `m = 2`: `d/dz [z**2/(z + 2)] = (2 z (z + 2) - z**2)/(z + 2)**2 = 5/9` at `z = 1`: **0.5555555556** (trapezoid on `abs(z - 1) = 0.5`: `0.5555555555555554`). This is exactly the catalog row `z**2/((z - 1)**2*(z + 2)) at z = 1`, found by the *rewritten* key `pow(sub(z, 1), 2)`.

**Failing marker.** `residue(z**2/((z - 1)*(z - 2)*(z + 2)), z, 1)` gives `mul/2 A A'` (different children): the marker is **false**, the double-zero fusion is not a candidate, the classifier finds three **simple** poles and rung 4 gives `P(1)/Q'(1) = 1/((1 - 2)(1 + 2)) = -1/3`. The trail records `[Table: pass, Linearity: pass, Classify: applied, Quotient: applied]`; the stamp is `ContourChecked`. (The three simple residues are `-1/3` at `1`, `1` at `2`, `1/3` at `-2` (trapezoid on `abs(z - a) = 0.3`: `-0.3333`, `1.0000`, `0.3333`); they sum to `1 = lim z f(z)`, the invariant of 7.7.)

## 17.4 Example D — `$eval` text through the regex lexer: an essential-free Laurent residue and a unit-circle trigonometric integral

```vetra
$async $fn:"repl_residue"(&RstAsyncService svc, u64 tc) -> Result[ResPlan, RstError] {
    $var: $handle[Result[ResPlan, RstError]] h <- svc.eval_plan("residue(1/(z - sin(z)), z = 0)", RstWish::Both, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> classify -> Laurent -> verify, cached by canonical token hash
}
```

Tokens: `residue KEYWORD`, `( OP`, `1 NUMBER`, `/ OP`, `( OP`, `z IDENT`, `- OP`, `sin IDENT`, `( OP`, `z IDENT`, `) OP`, `) OP`, `, OP`, `z IDENT`, `= OP`, `0 NUMBER`, `) OP`. The Pratt parser yields a `Residue` request. Classification: `z - sin z = z**3/6 - z**5/120 + ...` has a **triple zero**, so the pole order is `3` (limits hand-off: `lim z**3/(z - sin z) = 6`). `m = 3 <= m_deriv_max` but the cost model prefers **Laurent division** (the derivative of `z**3/(z - sin z)` twice has a `0/0` limit). Series hand-off: `1/(z - sin z) = 6/z**3 + 3/(10 z) + 11 z/1400 + ...`; residue **3/10 = 0.3** (trapezoid on `abs(z) = 1`, 128 nodes: `0.2999999999999999`). Stamp `ContourChecked`; the catalog row `1/(z - sin(z)) at z = 0` yields the same value by `PhfExact`, which is how the table is cross-checked.

Second text: `"int_(0..2*pi) 1/(a + b*cos(t)) dt"` with `a = 2`, `b = 1`: `T`-class fusion, **unit circle**, `z = e**(i t)`: `1/(a + b (z + 1/z)/2) * 1/(i z) = (2/(i b)) /(z**2 + (2a/b) z + 1)`. Poles `z = -2 +- sqrt(3)`; only `-2 + sqrt(3)` (`abs = 0.268`) is inside; `Res = 2/(i * 2 sqrt(3)) = 1/(i sqrt(3))`; value `2 pi i * 1/(i sqrt(3)) = 2 pi/sqrt(3) =` **3.627598728** (Simpson with 2e4 panels: `3.627598728468433`; closed form `3.6275987284684357`). Region `a > abs(b)` (guard `NoSingOnContour`: no pole on `abs(z) = 1` iff `a != abs(b)`); `E16025` at `a = abs(b)`.

## 17.5 Example E — keyhole branch cut with an argument convention, and sums by the cot kernel

**Keyhole.** `integrate(x**(a - 1)/(1 + x), x, 0, $inf)` with `a = 0.3`: flat lines `pow/2 Z Ca` (non-integer `Ca`: class `B`, branch node), `add/2 C1 Z`, `div/2 Fpow A`: **keyhole fusion**. Plan: `BranchConv = ArgZeroTwoPi`, `ContourKind = Keyhole` (`eps -> 0`, `R -> inf`), enclosed pole `z = -1 = e^(i pi)` (order 1), `Res = e^(i pi (a-1)) = -e^(i pi a)`. Guards: `SmallArc` at `0` (`z f -> 0` iff `a > 0`), `LargeArc` at `inf` (`z f -> 0` iff `a < 1`); region `0 < a < 1`. Value `2 pi i Res/(1 - e^(2 pi i a)) = pi/sin(pi a) =` **3.883222077** (Simpson of the substituted integral `int e^(a u)/(1 + e^u) du` on `[-200, 200]`: `3.883222077451`). `E16025` at `a = 1.5` (arc at infinity does not vanish).

**Sum by the cot kernel.** `sum_(n=-inf..inf) 1/(n**2 + 1)`: kernel `pi cot(pi z)/(z**2 + 1)` (`Fcot` fusion); guard `KernelBound` on the squares `C_N` and `f = O(abs(z)**-2)`; poles of `f` at `+-i`: `Res(pi cot(pi z)/(z**2 + 1), i) = pi cot(i pi)/(2 i)`; `sum = -(Res(i) + Res(-i)) = pi coth(pi) =` **3.153348095** (formula evaluation: `3.153348094937162`; direct summation to `abs(n) <= 2e5`: `3.153338095`, gap `1.0e-5` equals the tail bound `2/2e5`). Stamp `QuadratureChecked` with the tail bound as `err_bound` (rigorous).

## 17.6 Example F — argument principle: counting zeros and the winding certificate

`count_zeros(z**5 + 3*z + 1, circle |z| = 1)`: `div/2 Fdg G` (log-derivative fusion; numerator `5 z**4 + 3` equals the derivative of the denominator, verified by hash-cons). Rouche: on `abs(z) = 1`, `abs(3 z) = 3 > abs(z**5 + 1) <= 2`, so the count equals that of `3 z + ...` = **1**. Winding certificate (4000 samples, adaptive step): `1.0000000000000033`, margin `3.3e-15 < 1/4` -> `WindingChecked`. On `abs(z) = 2`: `abs(z**5) = 32 > abs(3 z + 1) <= 7` -> **5** (winding `4.999999999999999`); the annulus `1 < abs(z) < 2` holds **4** zeros. The same machinery with `1 + L(s)` on the indented right-half-plane contour is the Nyquist count `Z = N + P`.

## 17.7 Example G — essential singularity: series residue with a tail bound, and inversion by Bromwich

`residue(exp(1/z)/(1 - z), z, 0)` in `abs(z) < 1`: classification: `exp(1/z)` is **essential** at `0` (limits: no finite limit along any ray; series: infinitely many negative powers), `1/(1 - z)` is holomorphic there. Laurent product: `c_(-1) = sum_(m >= 1) 1/m! = e - 1 =` **1.718281828** (trapezoid on `abs(z) = 1/2`, 256 nodes: `1.718281828459046`; `e - 1 = 1.718281828459045`). The truncated series carries the rigorous tail bound `sum_(m > N) 1/m! <= 1/(N! N)`.

`invert(1/(s*(s + 1)), Laplace, t = 1.2)`: poles `0` and `-1`; closing left (guard: `F -> 0` uniformly, `F = O(abs(s)**-2)`, `t > 0`): `f(t) = Res(e**(s t)/(s (s + 1)), 0) + Res(..., -1) = 1 - e**(-t)`. At `t = 1.2`: **0.698805788** (fixed Talbot, `M = 32`: `0.6988057880899`; closed form `0.6988057880878`, difference `2.1e-12`). The round-trip stamp re-applies the forward Laplace engine to `1 - e**(-t)` and recovers `1/(s (s + 1))` on `Re s > 0`.

## 17.8 Example H — trapezoid verification: exponential convergence

`Res(e**z/z**3, 0) = 1/2` on `abs(z) = 1`: absolute error of `T_N` is **1.4e-3** (`N = 4`), **2.8e-7** (`N = 8`), **1.3e-16** (`N = 16`). The verifier doubles `N` until `abs(T_2N - T_N) <= tol`; for a pole at distance `d` from the circle centre and radius `r`, the error decays like `(r/d)**N`, which is the basis of the radius rule `r <= (1/2) * dist` (error `<= 2**-N`: below `1e-19` at `N = 64`).

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16027` (region cap) |
| Stage B match | `O(region)` PHF probes + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16021`, `RstMatchError` |
| Stage C singular set | `O(deg)` root isolation per denominator + `O(s)` limit/series queries (`s` = singular candidates) | point arrays | per request | `E16022` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)` | memo DAG | tasks per request, speculative races | `E16021`, `E16027`, `E16028` |
| Stage E verify | `O(N)` evaluations (`N = 64` default) per result | stamp record | `N` vector lanes per result | `E16023` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16026` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `residue` / `Integral` | Maxima `residue` | Mathematica `Residue` | mpmath (contour / Talbot) | **Vetra RST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Residue at a point | series-based, may fail on essential | Taylor-based | series | none | **ladder: table, quotient, derivative, Laurent, essential by substitution; classification first** |
| Singularity classification | partial | none | `FunctionSingularities` (limited) | none | **explicit `SingKind`, two independent hand-offs, cross-check** |
| Contour integral planning | heuristic (meijerg) | heuristic | internal | none | **contour table with executable lemma guards (`GuardProof`)** |
| Branch cuts | implicit | implicit | implicit | n/a | **explicit `BranchConv` per plan; no residue at branch points (`E16022`)** |
| Verification | none | none | optional | n/a | **mandatory stamp (trapezoid / winding / quadrature) before publish** |
| Numeric fallback | separate (`quad`) | separate | `NIntegrate` | trapezoid/Talbot | **same engine, error target, deterministic, flagged** |
| Compile-time planning / caching | none | none | none | none | **phase 5.9, query-cached, EBR plans** |
| Peer engines | internal | internal | internal | none | **typed async hand-offs (10)** |

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally (zero order, `Q'(a) != 0`, holomorphic cofactor).
2. **Non-regular constraints** (equal operands, exponent integrality, order of a zero, degree gap) are checked in *verify*, not encoded as back-references.
3. **No residue at a branch point or accumulation point**, only an explicit error; essential points get a series residue with a tail bound.
4. **Sum of all residues on the sphere is `0`**: used as an invariant for rational and elliptic kernels (7.7, 7.16).
5. **A contour value is published only if every dropped arc has a `GuardProof`**; `NumericEvidence` guards downgrade the stamp to `QuadratureChecked` and are never labelled exact.
6. **Principal value is a separate request kind**; an ordinary integral through a pole on the axis is an error, never `0`.
7. **Pole collisions** (parameter values where orders change) are separate branches, not covered by the generic simple-pole formula.
8. **Orientation and winding numbers** are explicit; no contour is assumed simple unless `SimpleCurve` is proved.
9. **Verification circles exclude all other singularities**: radius rule `r <= (1/2) * dist` and `r <= (1/2) * radius of convergence`.
10. **Numeric results** are flagged `Numeric`, carry their `err_estimate`, are never published as exact; production profiles may forbid them (`allow_numeric_fallback = 0`).
11. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
12. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.
13. **Removable singularities** are holes: allowed on a contour, residue `0`.
14. **Branch conventions are plan-global**: mixing is rejected (`E16024`).

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Table round trip** | for each of the 160 P03.C03 rows with concrete constants, `T_64` on a certified circle equals the row's residue to `1e-12` (complex), failures block the Residue Tree build |
| **Catalog coverage** | every `RF`, `SP`, `CP`, `SM`, `AP`, `TR` row (and the 340 rules by route class) has a generated test expression that resolves to that leaf; every theorem leaf (`TH`, `RM`) is reachable by `lookup_guard`; every `PH`/`NU` rule through the binding table |
| **Classification** | removable / pole order 1-5 / essential / branch / accumulation examples classified identically by limits and series hand-offs; disagreements produce `Unknown` |
| **Contour benchmarks** | each `P05.C02` row with a numeric value agrees with an independent real quadrature (different rule family) to its stated precision; trigonometric 20, rational 20, Fourier 16, Gaussian/Fresnel 16, keyhole 24, hyperbolic 12, sums 36 |
| **Guard soundness** | adversarial integrands (arc that does not vanish: `deg Q - deg P = 1`; `a > 1` keyhole; Jordan with `w < 0` on the upper arc) raise `E16025`, never a value |
| **Branch cuts** | keyhole results independent of the equivalent `ArgZeroTwoPi` / `Principal` reformulations; mixed conventions rejected |
| **Fusion soundness** | each fusion family: fused result equals the unfused (Laurent / PF / derivative) result, including guard edges (`Q'(a) = 0`, pole collision `a = b`) |
| **Termination** | adversarial pole orders and deep products stop within `ladder_budget`; derivative blow-up routes to Laurent |
| **Argument principle** | integer counts match certified root isolation for random polynomials (degrees 3-12); Rouche decision agrees with winding certificate |
| **Inversion round trip** | `L{L^(-1){F}} == F` on the strip for the 15 P04.C02 inverse rows; Talbot agrees to `1e-10` |
| **Hand-offs** | each peer request/reply round trip deterministic; missed deadline skips an optional rung and raises `E16028` for a mandatory one; peer SHA change invalidates exactly dependent plans |
| **Numeric ladder** | `T_N` meets the error target for residues, Laurent coefficients, contour integrals; `err_estimate` bounds the true error on the test set |
| **Regex determinism / untrusted text** | identical results across lane counts and chunking; adversarial `$eval` strings terminate linearly |
| **Async ordering** | results independent of completion order; speculative races resolve by 12.6 |
| **Incrementality** | editing one function invalidates only its RST/summary/plan/code |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Rule catalog and container: [`residues.md`](./residues.md), [`residue-tree-container.md`](./residue-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md), [`gradient-tree-container.md`](../grad/gradient-tree-container.md), [`derivatives-regex.md`](../grad/derivatives-regex.md), [`derivatives-id-map.md`](../grad/derivatives-id-map.md), [`integral-shadow-tree-engine.md`](../integral/integral-shadow-tree-engine.md)
- Peer shadow-tree engines: [`limits-shadow-tree-engine.md`](../limits/limits-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md)

## 18.6 Open items

1. **Request spelling** (`residue`, `$res`, `contour_integral`, `winding`) and the attribute `@res_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16021..E16028` and the **opcode range** `0xB0..0xBF` have no registry entry.
3. **Complex-point extensions** of the limits and series request dialects (`point_kind` 3-4, `center_im`) are adopted by both sibling engines (10.2, 10.3); the remaining mismatch is the `LimitReply.kind` coding (this engine: 0 finite, 1 infinite, 2 does not exist, 3 oscillating; the limits engine: 0 finite, 1 +inf, 2 -inf, 3 unsigned inf, 4 DNE, 5 oscillating, 6 undetermined, 7 mode).
4. **Permanent id map** (`residues-id-map.md`, `residues-regex*.csv`) is specified (6.8) but not generated.
5. **Route classes** (5.4) are a group-level binding; the `AS`, `PH`, `TR` classes contain theory rules that only give structural contours, not values.
6. **Riemann-surface and multivariable global theory** (Riemann-Roch, Abel, period matrices, Grothendieck global residue) is outside the executable boundary (7.16); whether to add a symbolic algebraic-geometry peer is a scope decision.
7. **Guard proofs for non-rational kernels** (growth of `E`/`W` classes on arcs) rely on the limits engine's rigorous `leading_exp`; kernels with no rigorous bound yield `NumericEvidence` only.
8. **Budgets** (`m_deriv_max`, `trap_nodes`, circle ratio, cost weights) are design targets to be tuned by the benchmark plan.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `residues.md`, 874 lines, SHA-256 `b13f7abb98f973a3d72e7738d32fdcc8b91e7c137d02f98c73c5dbf33b78f87a` (identical to the container's coverage proof) |
| Catalog leaves | 776 (436 rows + 340 rules), 18 chapters in 10 parts |
| Route classes (section 5.4, by chapter and group title) | `TH` 66, `LA` 34, `RF` 120, `SP` 46, `CP` 171, `SM` 39, `AP` 55, `TR` 74, `RM` 43, `AS` 55, `PH` 35, `NU` 38 (sum 776) |
| P03.C03 groups | rational 30, exponential/trigonometric/hyperbolic 70, Gamma/Beta/zeta/digamma 28, Bessel/theta/elliptic 18, infinity and log-derivative 14 (sum 160); rows with an explicit `at z = ...` location: 138 |
| P05.C02 groups | trigonometric 20, rational 20, Fourier-type 16, Gaussian/Fresnel/Dirichlet/Frullani 16, keyhole/log 24, hyperbolic/rectangle 12, sums 36 (sum 144) |
| `RegexSet` capacity check | 776 leaves vs `max_set_patterns` 4096 -> 1 shard |
| Permanent-id plan | 18 blocks `0x00..0x11` (one per chapter), 238 blocks free (`0x12..0xFF`) |
| Parser | `regen.parse` helper (read-only import); classification script in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3, no third-party libraries (complex trapezoid on circles, Simpson, direct sums, fixed Talbot); results quoted in sections 7 and 17 |

The route-class split is a **group-level binding derived from the catalog's own headings**, not a semantic proof; it exists to make the automatic-vs-guard-lookup split explicit and reproducible. Regenerate this record whenever `residues.md` changes (its SHA-256 is embedded above).
