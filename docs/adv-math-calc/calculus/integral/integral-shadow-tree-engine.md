# INTEGRAL SHADOW TREE (`IST`) — AST-ALIGNED ANTIDERIVATIVE / DEFINITE-INTEGRAL TRAVERSAL, REGEX-DRIVEN RULE MATCHING, TECHNIQUE-LADDER PLANNING & ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Integral Shadow Tree (IST)**. It is the integration analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md), "GST") and is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`IstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which an integral can be requested, **matches** each integrand against the **Integral Tree** rule catalog ([`integral-tree-container.md`](./integral-tree-container.md), which indexes all 2690 entries of [`integrals.md`](./integrals.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a technique ladder (table, linearity, substitution, parts, reductions, partial fractions, special functions, Risch-style decision, definite-integral rules, contour/series/numeric hand-offs) and produces **integral plans** whose every result carries a **validity domain**, a **constant-of-integration policy** and a **verification stamp**.
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing `integrals.md` with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (Simpson / series / central difference); nothing in this specification was compiled or run.
- **NOTE**: The classification columns of section 5.4 (`table`, `special`, `named`, ...) are a **heuristic text classification** of catalog entries, not a semantic proof (same status as the `class` column of the GST). Soundness never rests on them: every closed form is verified (section 8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 3034 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `ed698502b48d...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::advmath` calculus and `$std::math`. Somewhere an **antiderivative**, a **definite or improper integral**, a **multiple integral**, a **principal value** or a **parameter-dependent integral** is requested (`integrate(f, x)`, `integrate(f, x, a, b)`; **PENDING CONVENTION**: the request spelling `$integrate` / `integral(...)` is not yet in the convention documents; the IST treats the calls `integrate`, `antiderivative`, `quad`, `$eval("integral(...)")` and the catalog's own `integral(...)` text as the request heads, see section 6.7). Evaluating that dynamically (a general-purpose integrator run at every call) costs search time at run time, repeats symbolic work, and may return a wrong closed form or a number without an error bar. A **compile-time shadow tree** does the matching and technique search *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a closed-form expression with its domain, or a quadrature program with an error target.

The defining difference from differentiation: **differentiation always succeeds on elementary input; integration may have no closed form, may succeed only on part of the domain, and may converge only conditionally.** The IST therefore plans *decisions* (which technique, which hand-off, closed form versus quadrature) and carries *conditions* (domain, convergence, branch cut) with every result.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong closed form** | every closed form is stamped by differentiation (derivative GST hand-off) or by a numeric spot check before publish; domain, convergence and constant policy travel with it (8) |
| 2 | **Fast** | exact `O(1)` perfect-hash table lookup first; regex only for fusion/family/text patterns; technique ladder ordered by cost (6, 7, 9) |
| 3 | **Honest about the boundary** | `ElemStatus` is `Elementary`, `NonElementaryProven` or `Undecided`; the exact decision boundary is stated in 7.10; `Undecided` is never reported as non-elementary |
| 4 | **Low compute** | hash-consed CSE of integrands, memoized integral DAG, shared sub-results across call sites, numeric-first when it is provably cheaper (9) |
| 5 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 6 | **Exhaustive** | every integral-requesting construct class in 5.1 is handled; every one of the 62 catalog chapters is bound in 5.4 |
| 7 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16001..E16008`; budgets on every search loop (7.4 termination guard) |
| 8 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic PRNG seeds for spot checks and Monte Carlo, no completion-order dependence (12.6) |

## 1.3 Where the IST sits

New compile phase **5.6 "Integral Shadow"** (**PENDING CONVENTION**: phase number proposed; the GST occupies 5.5) between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, shapes and constants known) and runs again after monomorphization for generic functions (one IST per instantiation, like VIR). It **needs the derivative GST** for verification (section 10.1) and is *needed by* the GST only in one direction: integrals that appear inside a differentiated function are differentiated by the Leibniz rule (section 10.1), so the two shadow trees reference each other's summaries but never each other's internals.

| # | Phase (compilation-engine section 1.4) | IST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | provides node types, constants, `$const` values, parameter ranges |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields read by an integrand) |
| 5.5 | Gradient Shadow (GST) | peer: derivative of an antiderivative, Leibniz rule for parametric integrals |
| **5.6** | **Integral Shadow (this spec)** | **build IST, match rules, region analysis, ladder plan, verify** |
| 6 | Decorator/macro expansion, monomorphization | re-key IST per instantiation |
| 7 | VIR construction | consumes the plan: emits `integ.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted closed forms and quadrature kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `INTEG_*` ops and quadrature kernels (12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    IST["Integral Shadow Tree<br/>(SoA, same ids)"]
    IT["Integral Tree<br/>(rule catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Technique ladder<br/>(plan + cost model)"]
    PEERS["Peer engines<br/>deriv GST / PF / residue / series / limits / transforms / func-approx"]
    PLAN["IntegPlan<br/>(closed form + domain + stamp, or quadrature program)"]
    VIR["VIR integ.* / Tier-1..3 JIT"]

    SRC --> AST --> IST
    IT <--> IST
    RX <--> IST
    IST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "IST" adds on top of existing pieces

| Existing piece | What it already provides | What the IST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel integral-oriented annotation tree (request kind, bounds, region) |
| Integral Tree (`integral-tree-container.md`) | rule lookup by head/shape, rule programs, `IntegEmitter`, `QuadratureFallback` contract (its section 11) | the **traversal that asks the right question for every node**, the technique ladder, composition, domain/convergence tracking, verification, cross-engine hand-offs |
| Derivative GST | derivative plans | verification by differentiation; Leibniz-rule differentiation of parametric integrals |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **integrand-pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **IST** | Integral Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *integrand-region* node |
| **Request** | A node asking for an integral: kind (indefinite, definite, improper, principal value, multiple, line/surface, parametric), variable(s), bounds, parameters, result wish (`Symbolic`, `Value`, `Both`), tolerance |
| **Integrand region** | The sub-DAG below a request: all nodes that depend on an integration variable. Only region nodes get an `IstNodeHot` record |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `V/C/L/Q/R/S/G/U/W/D`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `f'(g(x)) * g'(x)`, `f'(x)/f(x)`) as one catalog leaf or rule instance |
| **Technique ladder** | Fixed cost-ordered list of integration techniques (7.1); each rung either returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`IntegPlan`)** | Execution-ready description: closed-form program or quadrature program, validity region, constant policy, stamp |
| **Region (`IstRegion`)** | Union of real intervals (and complex-branch flags) on which a result is valid; singularities and branch cuts are its complement |
| **Stamp (`IstStamp`)** | Verification evidence attached to a result: `Differentiated`, `SpotChecked`, `Quadrature`, `Tabulated`, `Unverified` (8.4) |
| **ElemStatus** | `Elementary`, `NonElementaryProven`, `Undecided` (7.10) |
| **Summary (`FunctionIntegSummary`)** | Interprocedural abstraction of a function used as an integrand or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `IST` annotation arrays, (2) `FunctionIntegSummary`, (3) one `IntegPlan` per request, (4) emitted code (VIR / bytecode / quadrature kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: IstReqKind : u8 {
    None = 0, Indefinite = 1, Definite = 2, ImproperInf = 3, ImproperSing = 4, PrincipalValue = 5, FinitePart = 6,
    Multiple = 7, Line = 8, Surface = 9, Parametric = 10,        # parameter-dependent integral (Feynman / Leibniz)
    ContourClosed = 11, Fractional = 12, DiscreteSum = 13        # DiscreteSum: routed to the summation path, not integrated
}

$enum: IstNodeKind : u8 {
    Constant   = 0,   # no dependence on any integration variable: factors out (linearity)
    Integrand  = 1,   # depends on an integration variable
    Parameter  = 2,   # depends on a requested parameter (Feynman) or a $param field, not on the variable
    PiecewiseI = 3,   # abs, sign, max, min, floor, ternary, piecewise: split at breakpoints first
    Discrete   = 4,   # integer / boolean / index: never integrated (sum path)
    Distribution = 5, # delta, Heaviside, principal-value kernel: Distributional result only
    Opaque     = 6    # foreign / unknown callee without summary: needs @integ_rule or numeric fallback
}

$enum: IstMatchSource : u8 {
    None = 0, PhfExact = 1, RegexFusion = 2, RegexText = 3, NamedClass = 4, Structural = 5, UserRule = 6,
    Handoff = 7,          # result came from a peer engine (PF, residue, series, transform, limits)
    Numeric = 8           # quadrature program, flagged
}

$enum: IstTechnique : u8 {                       # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, Substitution = 2, Parts = 3, TrigHyp = 4, Weierstrass = 5, Algebraic = 6, Euler = 7,
    Reduction = 8, PartialFractions = 9, SpecialFunc = 10, Risch = 11, DefiniteRule = 12, Feynman = 13,
    Contour = 14, SeriesTerm = 15, TransformTable = 16, Numeric = 17, None = 255
}

$enum: ElemStatus : u8 { Elementary = 0, NonElementaryProven = 1, Undecided = 2 }
$enum: ConstPolicy : u8 { Symbolic = 0, PerComponent = 1, Zero = 2, Anchored = 3, NoneDefinite = 4 }   # 8.3
$enum: IstStampKind : u8 { Unverified = 0, Tabulated = 1, Differentiated = 2, SpotChecked = 3, Quadrature = 4, ProvenNone = 5 }
$enum: ConvKind : u8 { Absolute = 0, Conditional = 1, Divergent = 2, Unknown = 3, NotApplicable = 4 }
$enum: IstWish : u8 { Symbolic = 0, Value = 1, Both = 2 }

$enum: IstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, HasPole = 16, HasBranchCut = 32, FromText = 64,
    Linear = 128, Even = 256, Odd = 512, Periodic = 1024, Positive = 2048, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: IstNodeHot {
    u32 rule;            # Integral Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # IstNodeKind
    u8  match_source;    # IstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # IstFlag bitset
    u8  technique;       # IstTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: IstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 inner_node;      # substitution candidate g(x) recorded by a fusion transition
    u32 cofactor_node;   # node holding the constant ratio integrand / (g' * f'(g))
    u16 guard_note;      # DomainGuard id from the Integral Tree, if any
    str note;            # human-readable match/ladder trace (--emit=integ-trace only)
}

$struct: IstRegion {     # validity region: sorted disjoint intervals; breakpoints are poles/cuts
    $arr[f64] lo; $arr[f64] hi; $arr[u8] open_lo; $arr[u8] open_hi;
    $arr[u32] breakpoint_nodes;     # AST nodes that created each excluded point (diagnostics)
    u8 complex_branch;              # 1: result uses a principal branch (ln, sqrt, asin of complex arg)
}

$struct: IstStamp {
    u8  kind;            # IstStampKind
    u8  n_points;        # spot-check points used (0 unless SpotChecked)
    f64 max_rel_err;     # worst observed relative error of the stamp check
    u32 deriv_plan;      # derivative-GST plan handle used for Differentiated (0 = none)
    u64 seed;            # deterministic seed (node id, plan hash) for the sample points
}

$struct: IntegStep {     # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;     # status: 0 applied, 1 reduced, 2 handoff, 3 passed
    u32 child_request;   # request id of the reduced sub-integral (or 0)
}

$struct: IntegResult {
    u32 expr;                       # handle of the closed-form expression (or 0xFFFFFFFF for numeric-only)
    IstRegion region;               # validity domain
    u8 const_policy;                # ConstPolicy
    u8 elem_status;                 # ElemStatus
    u8 conv;                        # ConvKind (definite/improper)
    IstStamp stamp;
    f64 value; f64 err_bound;       # numeric value + rigorous-or-estimated bound (NaN when symbolic only)
    u8 err_is_rigorous;             # 1 only for bounds from a proved estimate (e.g. tail bound), else 0
    $arr[IntegStep] trail;          # technique trail (deterministic order)
}

$struct: IntegPlan {
    u64 plan_hash;                  # content hash of (def, request, wish, tol, rules_sha, O-level)
    u8  req_kind;                   # IstReqKind
    u32 n_results;
    $arr[IntegResult] results;      # post-order; the last one answers the request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: FunctionIntegSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  integrand_class;            # if the function is used as an integrand: ElemStatus-style class tag
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST: all IST arrays are *parallel arrays over region-dense indices*. The build step assigns each integrand-region node a dense index (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region), so memory scales with the sum of integrand sizes, not with the AST. `IstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `IntegResult` records are sparse (one per request plus one per reduced sub-request).

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; assign `node_kind` relative to each request's variable set; `height`; hash-cons id | per function | IST skeleton, `ExprDag` view |
| B | **Match** | For each integrand-region node: Integral Tree PHF -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Region** | Singularity, branch-cut and breakpoint analysis; convergence class of improper requests; symmetry flags (`Even`/`Odd`/`Periodic`) | per request (interval arithmetic) | `IstRegion`, `ConvKind` hints |
| D | **Plan** | Technique ladder with cost model and budgets (7, 9); reduced sub-requests; hand-offs | per request (tasks) | `IntegPlan` skeleton (unverified) |
| E | **Verify** | Stamp every closed form (8.4): derivative-GST differentiation, else numeric spot check; quadrature results get an error bound | per result | stamped `IntegResult`s |
| F | **Emit** | Instantiate rule programs through `IntegEmitter` into VIR / bytecode / quadrature kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` closed form unless `IstConfig.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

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
            if is_request(n): open_request(n)     # records var, bounds, params, wish, tol; marks its integrand sub-DAG as region
```

- **No recursion** (deep generated integrands cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`. Equal sub-expressions get one id: the basis for CSE (9.3), for the memoized integral DAG (`IntegMemoCache`, container section 10) and for the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the catalog's key32, which is FNV-1a of the whitespace-free expression text): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `cbrt(y) -> y**(1/3)`, `log_b(y) -> ln(y)/ln(b)`, `a**x -> exp(x*ln(a))` for constant `a`, `sec/csc/cot/sech/csch/coth -> reciprocal of cos/sin/tan/cosh/sinh/tanh`, associative-commutative operands sorted by hash-cons id. Both the catalog and the program text pass through the same canonicalizer, which is what makes `x * e**(x**2)` and `x*exp(x**2)` the same key.
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `x#k`, so an integration variable bound by a request is a fresh *bound* variable and cannot be captured by an outer `x`.
- **Variable sets**: a request names its integration variables `V = {x}` (or `{x, y, ...}` for `Multiple`). A node is `Integrand` if it depends on a member of `V`; `Parameter` if it depends only on other symbols that vary (a `$param` field, a requested Feynman parameter); `Constant` otherwise. This is the integral analogue of the GST's *active input* split, and is recomputed per request.

## 4.3 Statements and assignments

| Source form | IST handling |
| :--- | :--- |
| `y <- integrate(f, x);`, `y = ...;`, `e -> y;`, chained `a <- b <- e;` | one definition `y#k := request`; the plan result is bound to `y#k`; later uses of `y#k` as an integrand constant are `Constant` |
| `(a, b) <-- (integrate(f, x), integrate(g, x))`, `-->` | arity-checked parallel definitions; the two requests are independent tasks and share CSE |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `s += integrate(...)`, `++ / --` | desugared to `s#k+1 := s#k op request`; `++`/`--` are `Discrete` |
| `+++` cumulative sum | `Discrete` path (summation); a cumulative *integral* on a grid (`cumtrapz`-style library call) is a `Numeric` request with the grid as nodes |
| assignment into a place (`a[i] <- integrate(...)`) | the request is hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time (closed form or quadrature) when its inputs are constants; the value is folded |

## 4.4 Control flow

| Construct | IST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside an integrand** | `PiecewiseI`: the planner finds the breakpoints (where the predicate changes) by solving the predicate boundary (solve-engine hand-off when not linear), splits the interval at them and integrates each piece with its own sub-request; sum by linearity over intervals |
| `$if` **around** a request | the request is planned once per branch; both plans are cached; the runtime picks one (no integral is computed for the untaken branch) |
| `$switch` / `$match` on the integrand | arm-wise split as for `$if`; arms with unreachable guards are dropped |
| `$loop`, `$for`, `$while`, `do..while`, for-each containing a request | **loop-invariant integrand** (hash-cons id independent of the loop variable and loop-carried state): the request is hoisted out of the loop and planned once; **loop-variant** integrand with the loop variable as a parameter: planned once as a *parametric* request `I(t)`, evaluated per iteration (closed form in `t` if one exists, else a vectorized quadrature kernel); loop-carried integrand: per-iteration quadrature only |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan |
| `$yld` generators | a request inside a generator is planned once; each resume re-evaluates with new parameters |
| `$try / $catch / $finally`, `$defer` | `IntegError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time (the plan stores the error) unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; an integral inside a stage is planned with the stage's own IST; no integral crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is an integrand:
1. *Intrinsic / library integrand* with a catalog leaf (`sin`, `erf`, `Gamma`, ...) -> matched by section 6 (`PhfExact` or `NamedClass`).
2. *User function used as integrand* `integrate(f, x)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget` (reuses VIR inliner heuristics), else summarized (`FunctionIntegSummary`): a body with control flow becomes a `PiecewiseI` integrand, a body with loops/mutation/foreign calls becomes `Opaque`.
3. *Recursive function (SCC)* -> never integrated symbolically (the integrand has no finite expression): `Numeric` request with the call as the evaluated kernel; summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@integ_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the numeric ladder (section 7.15) flagged `Numeric`, else error `E16001`.

**Classes (`$cls`).** `$param[...]` fields (and `$pbuf`, `$preg`, ...) read by an integrand are **`Parameter`** nodes: a request whose integrand depends on them is planned as a `Parametric` request, so the class summary records `d result / d field` availability (the Leibniz rule, 10.1). Each `$mtd` gets its own IST/summary keyed by `(impl, method, instantiation)`. A `ClassIntegSummary` unions the requests of all methods. Virtual dispatch uses the concrete summary when devirtualized; otherwise the call site uses the conservative union of the overriding methods' `depends_on_param` and plans each override separately. Non-parametric fields are `Constant`. Constructors (`ClassNew`) initialize fields as constants; reads afterwards are `Parameter`.

## 4.6 Equations and implicit constructs

| Construct | IST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Exact differential `M dx + N dy` | exactness test `dM/dy == dN/dx` (derivative-GST hand-off, hash-cons equality of the two derivatives); potential `F` by integrating `M` in `x` then fixing the `y`-dependent constant | `Exact Differential (Implicit Opposite)` |
| Parametric curve/surface `x(t), y(t)` | `integral(y dx) -> integral(y(t) x'(t) dt)` (`Parametric Integration`) | P01.C01, P05.C02 |
| `$einsum` over an integration index | the integral is a contraction over a continuous index: Fubini condition checked, then a plain `Multiple` request | P07.C12 |
| Integral equations (Volterra, Fredholm) | **not planned by the IST**: recognized (P07.C21) and handed to the solver (`$std::advmath` diffeq / integral-equation solvers); the IST only integrates the kernel | P07.C21 |
| Stochastic integrals (Ito, Stratonovich) | `Distribution`-like separate semantics: result kind `Stochastic`, never confused with Riemann integrals; closed rows from P07.C15 | P07.C15 |
| Fractional integrals `I**a f` | Riemann-Liouville definition as a `Fractional` request; power-rule leaf when `f` is a power, else numeric with Gamma weights | P02.C01, P07.C22 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the IST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to an integration variable | the variable `V` | `Integrand` | none (class `V`) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | linearity split | `Integrand` | `Sum`, `Difference`, `Linearity` |
| `a * b`, `a / b` | constant-factor extraction; else product/quotient families | `Integrand` | `Constant Multiple`, parts, quotient parts, partial fractions |
| `a ** b` | power rule, exponential, `x**x` (non-elementary row), binomial differential | `Integrand` | `Power Rule`, table, Chebyshev |
| `a // b`, `a % b`, bit/shift/compare/logical | `Discrete` unless inside a predicate | `Discrete` | none |
| `x as T`, `abs`, `sign`, `max`, `min`, `floor`, `ceil`, `round`, ternary, `$match` | piecewise; split at breakpoints | `PiecewiseI` | section 4.4 |
| `f(args)`, `obj.m(args)` | library integrand or user callee | by callee | 4.5, section 6 |
| `x \|> f \|> g` | composition: substitution candidate (7.3) | `Integrand` | `u-Substitution` |
| `integrate(...)`, `$eval("integral ...")`, catalog `integral(...)` text | **a request** | request | 6.6, 6.7 |
| `sum(...)`, `prod(...)`, `a[i]` over an index | summation, not integration | `Discrete` | discrete chapters P05.C06-C07 |
| `A @ B`, `$einsum`, `$eigval`, `$diagconv` inside the integrand | matrix-valued integrand: elementwise integral, or matrix-exponential forms | `Integrand` (matrix-valued) | P05.C05, P02.C07 |
| `(a, b, c)` tuple | vector-valued integrand (componentwise) | `Integrand` | structural |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the IST adds no statement kinds, it only recognizes **where a request sits** and what it depends on. `$jump` regions are not hoisted (the request stays in place, planned independently).

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.6) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Custom activation expressions given as strings (the activation library's custom layer) | regex lexer path; P04 named leaves by registry name |
| Foreign snippets (`$translate: true`) | translated to VIR first; the IST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of `integrals.md` / the Integral Tree

*Computed*: classification of the 2690 catalog leaves by the form of their text (heuristic, applied by the generator; priority order `rule`, `named`, `nonelem`, `table`/`special`, `definite`, `descr`):

- `rule` = rule lines (65): structural combinators invoked by the ladder.
- `table` = indefinite row whose result ends in `+ C` and uses elementary functions only; `special` = same, but the result names a special function (`erf`, `erfi`, `Si`, `Ci`, `Ei`, `li`, `Li2`, `Gamma`, elliptic `F`/`E`/`Pi`, Fresnel, Bessel, Lambert `W`, ...).
- `named` = leaves of the Sentinel activation library (Part P04, 318): reached by registry name, never by shape.
- `nonelem` = rows that explicitly state a non-elementary status.
- `definite` = rows with bounds (`..`), `integral`, principal-value or finite-part text; `descr` = remaining descriptive entries (theorems, definitions, containers).

`rule + table + special + nonelem + definite` leaves are reachable by **automatic matching** (2006 flat-matchable plus 65 structural); `named` leaves by `lookup_name`; `descr` leaves through the **intrinsic binding table** (6.7) or an explicit `@integ_rule("<leaf name>")`, never by guessing.

| branch | chapter | leaves | rule | table | special | named | nonelem | definite | descr | how the IST reaches them |
|:---|:---|---:|---:|---:|---:|---:|---:|---:|---:|:---|
| P01.C01 | Core rules | 20 | 20 | 0 | 0 | 0 | 0 | 0 | 0 | ladder rungs 1-5: linearity, parts, u-sub, FTC, tabular (`Structural`) |
| P01.C02 | Integrals Table | 146 | 0 | 128 | 15 | 0 | 2 | 0 | 1 | rung 1 table lookup, `PhfExact` + `RegexFusion` |
| P01.C03 | Higher-order patterns | 10 | 0 | 0 | 0 | 0 | 0 | 1 | 9 | n-fold repeated integral: Cauchy formula (`Structural`) |
| P02.C01 | Advanced Integration Rules | 33 | 33 | 0 | 0 | 0 | 0 | 0 | 0 | rule combinators: parametric, exact differential, Fubini, Jacobian, quadrature (`Structural`) |
| P02.C02 | Activation Functions | 41 | 0 | 32 | 8 | 0 | 1 | 0 | 0 | activation call heads: table + rung 10 special-function reduction |
| P02.C03 | Softmax Family , s_i = e** / sum_k e**) | 8 | 0 | 6 | 0 | 0 | 0 | 2 | 0 | softmax family: potential recovery (log-sum-exp), vector-valued |
| P02.C04 | Loss Functions | 19 | 0 | 16 | 1 | 0 | 0 | 2 | 0 | loss heads: table + fusion |
| P02.C05 | Statistics and Probability | 22 | 0 | 6 | 6 | 0 | 0 | 10 | 0 | density/CDF heads: erf family, Gaussian moments (`PhfExact`) |
| P02.C06 | Special Functions | 53 | 0 | 20 | 26 | 0 | 1 | 6 | 0 | special-function heads: rung 10 reductions |
| P02.C07 | Vector and Matrix Calculus | 21 | 0 | 20 | 0 | 0 | 0 | 1 | 0 | matrix/vector potentials: matrix-valued path (section 7.13) |
| P03.C01 | Core Integration Rules | 10 | 10 | 0 | 0 | 0 | 0 | 0 | 0 | explicit rule forms (`Structural`) |
| P03.C02 | Basic and Algebraic | 30 | 0 | 30 | 0 | 0 | 0 | 0 | 0 | table + radical/rational families |
| P03.C03 | Exponentials and Logarithms | 21 | 0 | 21 | 0 | 0 | 0 | 0 | 0 | table + parts (`ln`, `a**x`) |
| P03.C04 | Trigonometry ) | 26 | 0 | 22 | 0 | 0 | 0 | 4 | 0 | table + trig reductions |
| P03.C05 | Inverse Trigonometry | 12 | 0 | 12 | 0 | 0 | 0 | 0 | 0 | table + parts (inverse trig) |
| P03.C06 | Hyperbolic | 16 | 0 | 16 | 0 | 0 | 0 | 0 | 0 | table + hyperbolic reductions |
| P03.C07 | Inverse Hyperbolic | 9 | 0 | 9 | 0 | 0 | 0 | 0 | 0 | table + parts (inverse hyperbolic) |
| P03.C08 | Error Functions ) | 10 | 0 | 0 | 10 | 0 | 0 | 0 | 0 | special-function reduction (erf family) |
| P03.C09 | Gamma and Beta ) | 8 | 0 | 2 | 4 | 0 | 0 | 2 | 0 | special-function reduction (Gamma/Beta) |
| P03.C10 | Lambert W, Polygamma | 5 | 0 | 1 | 4 | 0 | 0 | 0 | 0 | special-function reduction (Lambert W, polygamma) |
| P03.C11 | Integral Functions  and Definite Benchmarks | 23 | 0 | 2 | 10 | 0 | 0 | 11 | 0 | special-function reduction (Si/Ci/Fresnel/Li) + definite benchmarks |
| P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid ... | 87 | 0 | 0 | 0 | 87 | 0 | 0 | 0 | `NamedClass` lookup; antiderivative tag drives rung 10 or quadrature |
| P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax ... | 63 | 0 | 0 | 0 | 63 | 0 | 0 | 0 | `NamedClass` lookup |
| P04.C03 | Activations: Adaptive: complex, EIS, fractional ... | 74 | 0 | 0 | 0 | 74 | 0 | 0 | 0 | `NamedClass` lookup; adaptive parameters become parametric inputs |
| P04.C04 | Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax ... | 94 | 0 | 0 | 0 | 94 | 0 | 0 | 0 | `NamedClass` lookup |
| P05.C01 | Polynomial Space | 16 | 0 | 11 | 0 | 0 | 0 | 1 | 4 | polynomial containers: termwise table |
| P05.C02 | Vector Space and Vector Calculus | 21 | 0 | 0 | 0 | 0 | 0 | 15 | 6 | vector/line/curve integrals: section 7.13 |
| P05.C03 | Function Spaces and Functional Integrals | 16 | 0 | 4 | 0 | 0 | 0 | 12 | 0 | functional/path integrals: `Distributional` or numeric only |
| P05.C04 | Tensors | 10 | 0 | 0 | 0 | 0 | 0 | 10 | 0 | tensor integrals: section 7.13 |
| P05.C05 | Matrices | 17 | 0 | 10 | 0 | 0 | 0 | 7 | 0 | matrix integrals: section 7.13 |
| P05.C06 | Number Theory and Discrete Structures | 12 | 0 | 2 | 1 | 0 | 0 | 9 | 0 | discrete sums: summation, not integration (`$sum` path) |
| P05.C07 | Discrete, q-, Time-Scale and Stochastic Calculus | 24 | 0 | 9 | 1 | 0 | 0 | 14 | 0 | discrete / q- / time-scale / stochastic: separate semantics |
| P06.C01 | Core Rules | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | rule combinators |
| P06.C02 | Rational Functions and Partial-Fraction Cases | 50 | 0 | 48 | 0 | 0 | 0 | 2 | 0 | rung 9 partial-fraction delegation |
| P06.C03 | Radicals - sqrt, sqrt, Euler Substitutions, Chebyshev ... | 71 | 0 | 71 | 0 | 0 | 0 | 0 | 0 | rungs 7-8: algebraic, Euler, Chebyshev |
| P06.C04 | General Quadratic Radicals R = a*x**2 + b*x + c  and ... | 37 | 0 | 23 | 0 | 0 | 0 | 4 | 10 | rungs 7-8: general quadratic radical |
| P06.C05 | Trigonometric and Hyperbolic Antiderivatives | 138 | 0 | 137 | 1 | 0 | 0 | 0 | 0 | rungs 4-6: trig/hyp reductions, Weierstrass |
| P06.C06 | Exponential-Trigonometric, Inverse-Function and Logarithmic ... | 115 | 0 | 103 | 12 | 0 | 0 | 0 | 0 | rungs 1, 5, 10: exp-trig, inverse functions, logs |
| P06.C07 | Reduction Formulas | 49 | 0 | 0 | 0 | 0 | 0 | 47 | 2 | rung 8: reduction formulas (recurrence programs) |
| P06.C08 | Non-Elementary Integrals and Their Special-Function Forms ... | 60 | 0 | 2 | 18 | 0 | 10 | 26 | 4 | rungs 10-11: special forms, Risch/Liouville decision rows |
| P07.C01 | Core Rules | 1 | 1 | 0 | 0 | 0 | 0 | 0 | 0 | rule combinators (definite) |
| P07.C02 | Gaussian Integrals and Moments | 42 | 0 | 0 | 0 | 0 | 0 | 42 | 0 | rung 12 catalog definite leaves: Gaussian family |
| P07.C03 | Wallis, Trigonometric Beta and Periodic Definite Integrals | 25 | 0 | 0 | 0 | 0 | 0 | 25 | 0 | rung 12 catalog definite leaves: Wallis / periodic |
| P07.C04 | Beta, Gamma, Frullani and Logarithmic Definite Integrals | 37 | 0 | 0 | 0 | 0 | 0 | 37 | 0 | rung 12 catalog definite leaves: Beta/Gamma/Frullani/log |
| P07.C05 | Logarithmic, Zeta-Type, Bose-Fermi and Catalan Integrals | 59 | 0 | 0 | 0 | 0 | 0 | 59 | 0 | rung 12 catalog definite leaves: zeta-type |
| P07.C06 | Euler Log-Trigonometric, Dirichlet, Fresnel and Oscillatory ... | 73 | 0 | 0 | 0 | 0 | 0 | 73 | 0 | rung 12 catalog definite leaves: log-trig, Dirichlet, oscillatory |
| P07.C07 | Named Integral Theorems and Evaluation Techniques | 32 | 0 | 0 | 0 | 0 | 0 | 30 | 2 | definite theorems and techniques (symmetry, Feynman) |
| P07.C08 | Orthogonality, Normalization and Weighted Integrals of ... | 54 | 0 | 0 | 0 | 0 | 0 | 51 | 3 | orthogonality/normalization of special functions |
| P07.C09 | Elliptic Integrals, AGM, Selberg, Mehta, Dixon-Anderson and ... | 49 | 0 | 0 | 0 | 0 | 0 | 36 | 13 | elliptic, AGM, Selberg-type |
| P07.C10 | Contour-Derived Integrals, Cauchy Principal Values and ... | 64 | 0 | 2 | 0 | 0 | 0 | 58 | 4 | residue hand-off + PV/finite part (7.14) |
| P07.C11 | Improper Integrals and Convergence Tests | 48 | 0 | 0 | 0 | 0 | 0 | 48 | 0 | convergence tests (section 7.12) |
| P07.C12 | Multiple Integrals - Fubini, Jacobians, Volumes, Moments ... | 148 | 0 | 0 | 0 | 0 | 1 | 65 | 82 | multiple integrals (section 7.13) |
| P07.C13 | Line, Surface and Volume Integrals, Vector-Calculus Theorems | 56 | 0 | 0 | 0 | 0 | 0 | 45 | 11 | line/surface/volume: section 7.13 |
| P07.C14 | Numerical Integration - Quadrature Rules, Nodes, Weights ... | 90 | 0 | 1 | 0 | 0 | 0 | 46 | 43 | quadrature rules: numeric ladder (section 7.15) |
| P07.C15 | Measure-Theoretic, Generalized and Stochastic Integrals | 62 | 0 | 0 | 0 | 0 | 0 | 47 | 15 | measure/stochastic: separate semantics |
| P07.C16 | Integral Inequalities | 51 | 0 | 0 | 0 | 0 | 0 | 32 | 19 | inequalities: bounds, not values (`Bound` result) |
| P07.C17 | Integral Representations of Special Functions | 52 | 0 | 0 | 1 | 0 | 0 | 48 | 3 | special-function integral representations |
| P07.C18 | Probability, Statistics and Information-Theory Integrals | 71 | 0 | 0 | 0 | 0 | 0 | 46 | 25 | probability integrals: expectation requests |
| P07.C19 | Machine-Learning Integrals - Activations, Kernels ... | 48 | 0 | 7 | 5 | 0 | 2 | 17 | 17 | ML Gaussian expectations |
| P07.C20 | Statistical-Mechanics and Physics Integrals | 48 | 0 | 0 | 0 | 0 | 0 | 36 | 12 | physics integrals: definite table |
| P07.C21 | Integral Equations | 34 | 0 | 1 | 0 | 0 | 0 | 31 | 2 | integral equations: Volterra/Fredholm (solver, not planner) |
| P07.C22 | Fractional Integrals, q-Integrals and Lattice Sums | 48 | 0 | 0 | 0 | 0 | 1 | 33 | 14 | fractional/q-integrals, lattice sums |
| **total** | 62 chapters in 7 parts | **2690** | **65** | **774** | **123** | **318** | **18** | **1091** | **301** | |

The 318 `named` leaves carry an antiderivative *tag* in their result text (*computed*): 60 `log(1+exp(.)) / Li_2(-exp(.)) / quadrature`, 47 `piecewise polynomial / spline`, 43 generic `antiderivative via Gauss-Kronrod quadrature / symbolic reduction`, 32 `erf / Ei / exponential-polynomial / quadrature`, 18 `radical / asinh / asin / algebraic`, 17 `termwise trigonometric`, 15 `log(cosh(.)) / series / quadrature`, 14 `orthogonal-basis / rational partial-fraction`, 12 `Riemann-Liouville / Grunwald-Letnikov fractional integral`, and 60 literal piecewise closed forms. The tag selects the ladder entry point (spline -> termwise polynomial integration; `Li_2` tag -> special-function reduction; generic tag -> quadrature) and is **advisory**: the verified result decides.

---

# 6. THE MATCHING ENGINE (INTEGRAL TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete` | `O(1)` | no match needed (constant: factored by linearity; discrete: sum path) |
| 2 | **Integral Tree PHF** on canonical key32 (container section 7.1), then canonical-hash verification (constants `a, b, c, k, n` bound as *parameters* of the leaf, not compared by value) | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (derivative cofactor, equality marker, constant ratio) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference -> `lookup_name` (activation registry, 318 `named` leaves) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, constant multiple, product, quotient, composition, parametric, exact differential, Fubini, Jacobian) | `O(1)` | `Structural` |
| 6 | `@integ_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (rational -> partial fractions; contour form -> residue; series-friendly -> series; transform-shaped -> transform engine) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.15) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16001` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`f'(g) * g'`, `g'/g`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and *non-regular* conditions specific to integration (the derivative cofactor `integrand == c * g' * F(g)` for a constant `c`, the discriminant sign of a quadratic, the integrality of an exponent) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the IST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "int:" bounds-kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "V"        # an integration variable
             | "C"        # constant w.r.t. the variable set (any)   | "C0" "C1" "C2" "Chalf" "Cm1"    # value-specialized constants
             | "L"        # affine in V: a*V + b with a a nonzero constant
             | "Q"        # quadratic polynomial in V
             | "Pn"       # polynomial of degree >= 3 in V
             | "R"        # rational function of V (P/Q with polynomial P, Q)
             | "S"        # sqrt of a quadratic: (a*V**2 + b*V + c)**(1/2)
             | "T"        # rational function of sin(V), cos(V) (or sinh/cosh): Weierstrass class
             | "G"        # non-affine inner-function candidate g(V) whose derivative may appear (substitution)
             | "W"        # parameter-dependent constant (varies with a requested Feynman parameter or a $param field)
             | "U"        # unclassified integrand sub-expression
             | "D"        # Discrete (index, predicate, integer)
             | "M"        # matrix-valued sub-expression
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fsq, Fexpg, Fdq)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (n = Integral Tree leaf)
```

The class lattice used by verify is `V < L < Q < Pn < R`, `S` and `T` separate, `G` above all (a `G` node can later be proved `L`/`Q` and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `sin(x)` | `call:sin/1 V` |
| `sin(x) * sin(x)` | `call:sin/1 V` -> `Fsin`; `mul/2 Fsin =` -> **`K(sin(x)**2)`** |
| `exp(-a*x**2)` | `pow/2 V C2` -> `Q`; `mul/2 Cm1 ...`; `call:exp/1 ...` -> **`Kgauss`** |
| `x * exp(x**2)` | `pow/2 V C2` -> `Fsq` (`G`, `g = x**2`); `call:exp/1 Fsq` -> `Fexpg`; `mul/2 V Fexpg` -> **u-sub fusion**, verify `integrand = (1/2) g' exp(g)` |
| `(2*x+3)/(x**2+3*x+5)` | `mul/2 C2 V` -> `L`; `add/2 L C` -> `L`; `pow/2 V C2`,... -> `Q`; `div/2 L Q` -> `Fdq`; verify numerator `==` derivative of denominator -> **log rule** |
| `x*exp(x)` | `call:exp/1 V` -> `Kexp`; `mul/2 V Kexp` -> **`K(x*e**x)`** (table leaf; cross-checks the parts plan) |
| `sin(x)/x` | `call:sin/1 V`; `div/2 Fsin V` -> **`Kdirichlet`** (definite-leaf candidate if bounds `0..inf`) |
| `(exp(-a*x) - exp(-b*x))/x` | two `call:exp/1 L` -> `Fe1`, `Fe2`; `sub/2 Fe1 Fe2`; `div/2 Fdiff V` -> **Frullani family** (needs bounds `0, inf`) |
| `1/(2 + cos(x))` | `call:cos/1 V` -> `T`; `add/2 C2 T` -> `T`; `div/2 C1 T` -> `T` -> **Weierstrass** rung |

## 6.4 Compiling the rule automaton (`IstRuleAutomaton`)

At build time the Integral Tree catalog (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[VLQ]`); `U` accepts any integrand class.
- **Pattern generation from catalog text**: catalog expressions use the symbols `a, b, c, k, n, p, m, s, t` for constants and `x` for the variable (`e**(k*x)`, `x**n (n != -1)`, `1 / (x**2 + a**2)`); the generator tokenizes the expression, maps constants to `C`, `x` to `V`, `f(x)`/`g(x)`/`u` to `U`/`G`, `k*x`/`a*x + b` to `L`, and moves each parenthesized side condition (`(a > 0)`, `(n != -1)`, `(|x| < a)`) into a **`DomainGuard`** attached to the leaf; the guard is not part of the regex.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `x**n` with `C` exponent loses to `x**2` with `C2`, which loses to the equality fusion `mul/2 V =`.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, the **derivative cofactor test** (for `G`-class fusions: ask the derivative GST for `g'`, then test `integrand / (g' * f'(g))` is a constant, 10.1), the integrality of exponents for Chebyshev/binomial rows, and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 2006 flat-matchable leaves (`table`, `special`, `nonelem`, `definite`) against `RegexLimits.max_set_patterns = 4096` -> `ceil(2006 / 4096) = 1` shard, partitioned (if the limit is lowered) by head family; the hot set holds only the fusion-trigger transitions (target: tens to low hundreds of patterns). Every `named` leaf (318) has only a name pattern in the `name-*` shard.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the Integral Tree SHA-256 (`ed698502...`, section 19).

### Built-in fusion families (each target is a catalog leaf or rule)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / rule (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, U)` | `Constant Multiple Rule` | `C` free of `V` |
| Linear inner | `call:F(L)`, `pow(C, L)` | table leaf `F` with factor `1/a` (e.g. `sin(k*x) -> -cos(k*x)/k`) | `a != 0` literal |
| u-substitution | `mul(Fdg, call:F(G))` | `u-Substitution (Chain Rule Opposite)` | cofactor constant |
| Power chain | `mul(pow(G, Cn), Fdg)` | `Power Rule (n != -1)` | `n != -1`; `n == -1` -> log |
| Log derivative | `div(Fdg, G)` | `Logarithmic Rule` -> `ln(abs(f)) + C` | numerator = `g'` (`=` or ratio) |
| Exponential chain | `mul(Fdg, call:exp(G))`, `mul(Fdg, pow(Ca, G))` | `Exponential Chain Opposite` | cofactor constant |
| Reciprocal derivative | `div(neg(Fdg), pow(G, C2))` | `Reciprocal Derivative Rule` -> `1/f + C` | as above |
| Product by parts | `mul(Alg, Trans)` with `Alg` in `{V, L, Q, Pn}` and `Trans` in `{exp, sin, cos, ln, atan, asin, ...}` | `Integration by Parts`, `Tabular` | termination guard (7.4) |
| Cyclic parts | `mul(call:exp(L), call:sin/cos(L))` | closed linear solve | returns to a multiple of itself |
| Trig/hyp powers | `pow(call:sin(V), Cn)`, `mul(pow(sin,Cm), pow(cos,Cn))` | reduction formulas (P06.C07), Wallis | `m,n` integers |
| Rational | `div(R, R)` | `Rational Functions and Partial-Fraction Cases` (P06.C02) | hand-off to PF engine |
| Quadratic radical | `call:sqrt(Q)`, `pow(Q, Chalf)`, `div(C, S)` | P06.C03-C04 rows, Euler | sign case of `a`, `b**2 - 4ac` |
| Binomial differential | `mul(pow(V, Cm), pow(add(Ca, mul(Cb, pow(V, Cn))), Cp))` | Chebyshev rows | three-integer test (7.10) |
| Gaussian | `call:exp(neg(pow(V, C2)))`, `...(mul(Cm1, mul(C, pow(V, C2))))` | Gaussian family (P07.C02) | bounds `-inf..inf` / `0..inf` |
| Frullani | `div(sub(call:F(mul(C, V)), call:F(mul(C, V))), V)` | `Frullani` row | `F(0), F(inf)` exist (7.11) |
| Dirichlet | `div(call:sin(L), V)` | Dirichlet rows (P07.C06) | bounds, convergence class |
| Square (equality) | `mul(U, =)` | `x**2`-type leaf instead of a generic product | hash-cons equality |
| Weierstrass class | rational in `sin`, `cos` | `Weierstrass (Half-Angle) Substitution` | class `T` |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The IST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= integral|integrate|antiderivative|PV|f\.p\.|inf
```

The `..` operator is the catalog's bound separator (`integral(0..inf) f(x) dx`); `inf` is lexed as a keyword only inside bounds. The grammar of an integral request in text is `integral[_D](lo..hi)? expr d<var>` and is parsed by the Pratt parser as a request node. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16006`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`IstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to Integral Tree leaves, for leaves that cannot be recognized from shape alone (`descr` class):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `integrate`, `antiderivative`, `quad`, `dblquad`, `tplquad`, `nquad`, `cumulative_integral`, `$eval("integral ...")`, `$int` (**PENDING CONVENTION**) |
| Advanced math | `$std::advmath` calculus-limits, series-approx, diffeq, geometry-fields libraries (line/surface/volume integrals, ODE quadrature) |
| Special functions / statistics | `$std::math`, `$std::numerics` special-function and distribution calls (expectation requests -> P07.C18) |
| Quadrature library | `$std::advmath` quadrature rules (P07.C14 rows: Gauss-Legendre, Gauss-Kronrod, Clenshaw-Curtis, Simpson, Romberg, tanh-sinh, Monte Carlo) |
| Layers / activations | Sentinel activation registry (`Activation("<name>")`) via `NamedClass` (P04, 318 leaves) |
| Linear algebra | `$std::linalg` matrix functions (matrix-exponential integrals, Lyapunov/Sylvester, trace/logdet potentials: P05.C05) |

An integrand intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../grad/derivatives-regex.md), [`derivatives-id-map.md`](../grad/derivatives-id-map.md)): `integrals-regex.csv`, `integrals-regex-sets.csv`, `integrals-id-map.md`. **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** `integrals.md` has no id column, so the IST allocates ids by the same word layout `word32 = bank << 16 | pid` with `bank = 0x0001` for the core catalog (bank table: Fourier engine section 3.2; 0x0000 belongs to the derivative id map) and `pid = block << 8 | slot`, where **`block` = global chapter index** (the 62 chapters, in catalog order, take blocks `0x00..0x3D`) and `slot` = position of the leaf in its chapter, appended **never reused**. The largest chapter (P07.C12, 148 leaves) fits in one 256-slot block, leaving blocks `0x3E..0xFF` (194 blocks) for growth and new chapters. A regex hit carries the permanent id, resolved to the leaf through the Integral Tree's `pid_to_leaf[]` table, then to the 8-byte hot leaf; ordinals change on rebuild, ids do not.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7), `named` leaves |

---

# 7. THE TECHNIQUE LADDER

## 7.1 Order, rung contract and early exit

A request that is not satisfied directly by an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified closed form or value), **Reduced** (a new, strictly simpler sub-request; the rung's identity is recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable".

| # | Rung (`IstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 1 | `Table` — perfect-hash / regex flat match (7.2) | integrand head matches a leaf | no |
| 2 | `Linearity` — sum, difference, constant factor (7.2) | `add`/`sub`/`mul(C, U)` at the root | no |
| 3 | `Substitution` — inner function whose derivative appears (7.3) | class `G` fusion verifies | no |
| 4 | `TrigHyp` — power/product reductions, Wallis (7.5) | trig/hyp powers and products | yes |
| 5 | `Parts` — LIATE with termination guard, tabular (7.4) | product `Alg * Trans`, lone `ln`, inverse trig | yes |
| 6 | `Weierstrass` (7.5) | class `T` | yes |
| 7 | `Algebraic` / `Euler` / Chebyshev (7.6) | class `S`, binomial differentials | yes |
| 8 | `Reduction` — recurrence programs (7.7) | parametrized powers `I_n` | yes |
| 9 | `PartialFractions` — delegation (7.8) | class `R` (or `R` after substitution) | no |
| 10 | `SpecialFunc` — erf, Si, Ci, Ei, li, Li, elliptic, incomplete Gamma/Beta (7.9) | known special family | no |
| 11 | `Risch` — elementary vs non-elementary decision (7.10) | `ElemStatus` still open | no |
| 12 | `DefiniteRule` — symmetry, even/odd, periodicity, substitution of limits, Frullani (7.11) | request has bounds | yes (tried *before* 3-10 for definite) |
| 13 | `Feynman` — parameter differentiation (7.11) | integrand has a natural parameter family | yes |
| 14 | `Contour` — residue hand-off (7.14) | rational/meromorphic on closed or infinite contours | yes |
| 15 | `SeriesTerm` — term-by-term integration, asymptotic evaluation (7.12, 10.4) | analytic integrand, radius known | yes |
| 16 | `TransformTable` — integral transform as an integral (10.5) | Laplace/Fourier/Mellin/Hankel-shaped | yes |
| 17 | `Numeric` — quadrature ladder (7.15) | all above `Pass`, or cost-model says cheaper | no (always last in the symbolic wish) |

For `IstWish::Value` on a definite request, rungs 12-17 run **before** the symbolic rungs when the cost model shows a numeric answer to the requested tolerance is cheaper (9.2). For `IstWish::Symbolic` the ladder stops after rung 11/12 with `Undecided` or `NonElementaryProven` plus the best special-function form, and never silently substitutes a number (E16001 if nothing applies).

**Reduction measure.** Every `Reduced` step must lower a well-founded measure `mu(request) = (tower_height, degree_sum, node_count)` in lexicographic order, **or** be a recognized cyclic form (7.4). A rung that cannot show a decrease returns `Pass`. This is the *global termination guard*; with it the ladder runs at most `ladder_budget` rung applications (target default 256 per request) before `E16007`.

## 7.2 Table lookup and linearity (rungs 1-2)

- **Table lookup** is the PHF hit of 6.1. The leaf's result program is instantiated with the bound constants; the **leaf's side condition** (`DomainGuard`) is evaluated: `x**n (n != -1)` with a constant `n = -1` is *not* a hit (it re-routes to `1/x`); `1/(x**2 + a**2)` is checked for `a != 0`.
- **Linearity**: `integral(c f + d g) = c integral(f) + d integral(g)`. Constant factors are extracted by `node_kind == Constant`. Sub-integrals are planned **independently and in parallel**; the result region is the **intersection** of the sub-regions; the constant policy collapses to one constant (`C1 + C2 -> C`). Convergence: for improper requests, linearity is valid only if **each part converges**; if a sum converges but the parts diverge (`integral(0..inf) (1/(x+1) - 1/(x+2)) dx = ln 2`), the planner **does not split**; it keeps the combined integrand and uses the antiderivative limit `[F(inf) - F(0)]` (7.12). That is the single most common unsoundness in calculators and the reason linearity carries a convergence check.

## 7.3 Substitution detection (rung 3)

Goal: find `g(x)` such that `integrand = c * g'(x) * h(g(x))` with `c` constant, `h` a catalog-integrable function.

```
candidates(node):        # inner-function candidates, bottom-up, deduplicated by hash-cons id
    for each sub-expression s of the integrand with node_kind Integrand and s not in {V, L-class bare variable}:
        if s is the argument of a call, the base or exponent of a power, or the denominator, or the radicand:
            add s as candidate        # these are the places where a chain rule produced an inner function
rank candidates by (outermost first, then fewest nodes)
for g in candidates (at most subst_budget, target 8):
    gp   <- derivative_gst.derive(g, x)                    # hand-off 10.1, memoized, async
    r    <- simplify(integrand / (gp * h_guess))           # h_guess: the integrand with g replaced by a fresh symbol u
    if r is free of V:                                     # ratio constant => substitution valid
        sub-request: integral h(u) du  (u fresh), result substituted back u := g(x)
        record in trail; return Reduced
```

`h_guess` is obtained by **abstracting** `g` in the integrand (replace every occurrence of `g` by the fresh class-`V` symbol `u`) and requiring that after the abstraction **no `x` remains** except through `g'`. This keeps the test linear (no search over `h`). Definite requests substitute the **limits** (`u(a)`, `u(b)`) and then do not substitute back; monotonicity of `g` on `[a, b]` is checked by the region stage (if `g` is not monotone, the interval is split at critical points of `g`, with the sign of `g'` per piece). Substitution that maps a finite interval to an infinite one (or the reverse) is recorded because it changes the convergence class. The **cost** is `O(candidates)` derivative queries; they are cache hits for repeated sub-expressions.

## 7.4 Integration by parts (rung 5)

**LIATE-style ordering** chooses `u` (differentiated) and `dv` (integrated): by default rank = Logarithmic > Inverse-trig > Algebraic > Trigonometric > Exponential (`u` takes the earliest class present); `dv` is the remainder. The planner generalizes the heuristic with a **solvability check**: `dv` must be integrable by rungs 1-3 (table or substitution) — a candidate split whose `dv` is not integrable is rejected before it is tried, which removes the classic dead ends.

**Termination guard.** Each parts step produces `u v - integral(v du)`; the new integrand `v du` is hashed:

1. if `mu(v du) < mu(u dv)` (degree or tower height dropped, as for `x**n * e**x`, `x**n ln x`, inverse trig): continue (**Reduced**);
2. if the hash-cons id of `v du` equals the id of an integrand already in this chain **up to a constant multiple** (cyclic: `e**x sin x`, `e**(a x) cos(b x)`, `sec**3`): stop and **solve the linear equation** `I = A + c I` (`I = A / (1 - c)` if `c != 1`; if `c == 1` the chain proved nothing and returns `Pass`);
3. otherwise `Pass` (no guessing); depth cap `parts_depth` (target 6).

**Tabular method** (`Repeated Integration by Parts (Tabular / Bernoulli)` rule): when `u` is a polynomial of degree `n` (derivative reaches 0) and `v^(n)`-chain stays within table leaves (`e**(a x)`, `sin`, `cos`, `(a x + b)**p`), the plan **skips the recursion** and emits `sum_(k=0..n-1) (-1)**k u^(k) v^(n-1-k)` directly with `n + 1` table rows; this is one rung application instead of `n`. Example: `integral x**2 e**x dx -> e**x (x**2 - 2x + 2) + C` (checked: derivative equals `x**2 e**x`). Cyclic example: `integral e**x sin(x) dx = e**x (sin x - cos x)/2 + C` (checked).

**Inverse-function integration (Laisant)** is tried for `f**(-1)(y)` heads (`asin`, `acosh`, `W`): `y f**(-1)(y) - F(f**(-1)(y)) + C` with `F' = f` supplied by rungs 1-3.

## 7.5 Trigonometric / hyperbolic reductions and the Weierstrass substitution (rungs 4, 6)

- **Powers and products of `sin`, `cos`** (and hyperbolic analogues): odd power of one function -> substitute the other (`u = cos x`); even powers -> power-reduction `sin**2 = (1 - cos 2x)/2`; products `sin(ax) cos(bx)` -> product-to-sum; `tan**n`, `sec**n` via the reduction formulas of P06.C07; `sec**n tan**m` by parity of `n, m`. Rules and closed forms are the P06.C05 rows (138 leaves).
- **Definite shortcuts**: `integral(0..pi/2) sin**n = ((n-1)/n) * integral(0..pi/2) sin**(n-2)` (Wallis; P07.C03). Example, *checked*: `I_6 = (5/16)(pi/2) = 0.490874`.
- **Weierstrass (half-angle)** `t = tan(x/2)`: `sin x = 2t/(1+t**2)`, `cos x = (1-t**2)/(1+t**2)`, `dx = 2 dt/(1+t**2)`; any class-`T` integrand becomes class `R` in `t` and is sent to the partial-fraction engine. Used **last** among trig rungs because it raises degrees; definite requests must split at the poles of `tan(x/2)` (`x = pi + 2 k pi`). Example, *checked*: `integral(0..pi) dx/(2 + cos x)` becomes `integral(0..inf) 2 dt/(3 + t**2) = (2/sqrt(3))(pi/2) = pi/sqrt(3) = 1.813799`; the Simpson check on the original integrand gives `1.813799`.
- Hyperbolic forms use `t = tanh(x/2)` or the exponential rewrite `e**x = w`, rational in `w`.

## 7.6 Algebraic and Euler substitutions, binomial differentials (rung 7)

Class `S` integrands `R(x, sqrt(a x**2 + b x + c))`:

| Case | Substitution | Result class |
| :--- | :--- | :--- |
| `a > 0` | Euler 1: `sqrt(R) = t - sqrt(a) x` | rational in `t` -> PF engine |
| `c > 0` | Euler 2: `sqrt(R) = x t + sqrt(c)` | rational in `t` |
| `R` has real roots `x1, x2` | Euler 3: `sqrt(R) = t (x - x1)` | rational in `t` |
| trig form `sqrt(a**2 - x**2)`, `sqrt(a**2 + x**2)`, `sqrt(x**2 - a**2)` | `x = a sin t`, `a tan t` (or `sinh`), `a sec t` (or `cosh`) | trig class `T` or elementary |

All sign cases of `a`, `b**2 - 4 a c` and the domain (`R > 0`) are catalog rows (P06.C03-C04, 108 leaves) and become the **leaf's guard**. **Chebyshev binomial differentials** `x**m (a + b x**n)**p` with rational `m, n, p`: elementary **iff** at least one of `p`, `(m+1)/n`, `(m+1)/n + p` is an integer (decided exactly, 7.10); the three cases give the substitutions `t = (a + b x**n)**(1/s)` (`p` integer: expand; `(m+1)/n` integer: `t**s = a + b x**n`; `(m+1)/n + p` integer: `t**s = a x**(-n) + b`).

## 7.7 Reduction formulas (rung 8)

The 49 P06.C07 leaves are **recurrence programs**: `I_n = alpha(n) f(x) + beta(n) I_(n-2)` (or `I_(n-1)`) for `sin**n`, `cos**n`, `tan**n`, `sec**n`, `x**n e**(a x)`, `x**n ln**m x`, `(x**2 + a**2)**(-n)`, `x**n sin x`, `ln**n x`. The rung unrolls the recurrence **at compile time** for constant `n` (up to `reduction_unroll`, target 32) down to a table leaf, producing a closed form; for symbolic `n` it emits the recurrence as a loop (`integ.reduce` VIR op) and marks the result `Recursive`. The measure `mu` decreases by `n` each step, so termination is immediate. The stamp is `Differentiated` for the unrolled closed form and `SpotChecked` for the loop form.

## 7.8 Partial fractions (rung 9, delegation)

Class-`R` integrands (and the `R`-class results of Euler/Weierstrass/exponential rewrites) go to the **partial-fractions engine** ([`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md), [`partial-fraction-tree-container.md`](../../math/partial-fractions/partial-fraction-tree-container.md)); interface in 10.2. The IST integrates the returned **terms**: `A/(x-r)**k -> A ln|x-r|` or `-A/((k-1)(x-r)**(k-1))`; quadratic factors `(Bx+C)/(x**2+px+q)**k` via the P06.C02 rows (`atan`, `ln`) and the reduction rung for `k > 1`. Hermite reduction (rational part by gcd only) is requested first so that the log part has a squarefree denominator; the **residue coefficients** `c_i` of `sum c_i ln(v_i)` come from Rothstein-Trager. Real/complex policy: the default is the **real form** (`atan`, `ln` of real quadratics); `Complex` policy keeps `ln(x - r)` with complex `r` and flags `complex_branch`.

## 7.9 Special-function reductions (rung 10)

When the integrand is **proven or known non-elementary** (7.10) or matches a `special` leaf, the result is expressed in a named special function, **never as an unevaluated integral**:

| Family | Typical integrands | Result (catalog form) |
| :--- | :--- | :--- |
| error | `e**(-x**2)`, `e**(x**2)`, `e**(-(x-mu)**2/(2 sigma**2))` | `erf`, `erfi`, `erfc` (P03.C08, 10 leaves) |
| sine/cosine integral | `sin(x)/x`, `cos(x)/x`, `sinh(x)/x` | `Si`, `Ci`, `Shi`, `Chi` |
| exponential integral, logarithmic integral | `e**x/x`, `1/ln(x)`, `x/ln(x)` | `Ei`, `li` |
| polylogarithm | `ln(1-x)/x`, `ln(x)/(1+x)` | `Li_2` (and `Li_s`) |
| elliptic | `1/sqrt((1-t**2)(1-m t**2))`, `1/sqrt(1 - k**2 sin**2 x)`, `1/sqrt(1 - x**3)` | incomplete `F`, `E`, `Pi` (modulus convention `m = k**2` stated by the leaf) |
| incomplete gamma / beta | `x**(s-1) e**(-x)`, `x**(a-1)(1-x)**(b-1)` | `Gamma(s, x)`, `B(x; a, b)` |
| Fresnel | `cos(x**2)`, `sin(x**2)` | `C_F`, `S_F` with the `pi/2` scaling stated by the leaf |
| Bessel family | `x**(n+1) J_n(x)` and `J_1`, `K_0` | `x**(n+1) J_(n+1)(x)`, `-J_0`, Struve combination |
| Lambert W / polygamma | inverse-function and `ln Gamma` integrands | P03.C10 rows |

Reduction to a special function uses (a) the catalog rows (P06.C08, 60 leaves; P02.C06, 53; P03.C08-C11) as **pattern -> form**, (b) substitution to a catalog shape (e.g. `x -> sqrt(t)` turns `e**(-x**4)` into an incomplete gamma), (c) parameter shifts (`erf(a x + b)` by linear inner). The result's region comes from the leaf's guard (e.g. `Ci`, `li` require `x > 0`). Special-function *evaluation* belongs to `$std::math` / `$std::numerics`; the IST only emits the symbolic form and its derivative check.

## 7.10 Risch-style decision: the exact boundary of what the engine decides

The engine returns an `ElemStatus` for every indefinite request that survives rungs 1-9. **Decided** (the engine produces either an elementary antiderivative or a *proof of non-elementarity* tied to the stated algorithm):

| # | Class | Procedure | Decision |
| :-: | :--- | :--- | :--- |
| R1 | Rational functions over `Q(params)` | Hermite reduction + Rothstein-Trager (via the PF engine); constants found over the splitting field | always `Elementary` (log part with algebraic coefficients) |
| R2 | Purely transcendental towers `Q(x)(t1, ..., tk)` with each `ti` the exp or log of an element of the previous field, `k <= tower_max` (target 3) and a constant field with **decidable zero test** | Hermite reduction, polynomial part, residue criterion, **Risch differential equation** `y' + f y = g` by degree bounds; trig/hyp integrands enter through the exponential rewrite with real recombination (flag `RealRecombined`) | `Elementary` or `NonElementaryProven` |
| R3 | `integral P(x) e**(Q(x)) dx`, `P, Q` polynomials | degree argument on `h' + Q' h = P` (Liouville) | decided; `e**(-x**2)`: no polynomial/rational solution -> `NonElementaryProven` (catalog row "Application: erf") |
| R4 | Chebyshev binomial differentials | three-integer criterion (7.6) | decided exactly |
| R5 | Quadratic radicals `R(x, sqrt(a x**2 + b x + c))` | Euler substitutions reduce to R1 | always `Elementary` |
| R6 | Catalog `nonelem` / Liouville application rows (P06.C08) | table of proven cases: `integral 1/ln x = li(x)`, `x**x`, `e**x/x`, `sin x/x`, `sqrt(1 - x**3)`... | `NonElementaryProven` with the cited reduction |

**Not decided** (returns `Undecided`, hands the integrand to rungs 10, 14-17 and **never** claims non-elementary): general algebraic extensions beyond R4/R5 (the Trager/Davenport algorithm and genus > 0 integrability are *not* implemented; hyperelliptic and elliptic cases are recognized **only** through catalog rows), mixed algebraic + transcendental towers, towers with `k > tower_max`, towers whose constant field has no decidable zero test (parameters needing case splits become **conditional** results with guards, never silent), integrands involving abs/piecewise (split first), integrands built from special functions not in the catalog (Bessel, hypergeometric beyond the rows), and any integrand over a field where the Risch differential equation cannot be bounded. `Undecided` + `Symbolic` wish -> `E16001`; `Undecided` + `Value`/`Both` -> numeric ladder.

## 7.11 Definite integral rules (rung 12) and parameter differentiation (rung 13)

Applied **before** the antiderivative path for requests with bounds when they shorten the work:

| Rule | Test | Effect |
| :--- | :--- | :--- |
| FTC / substitution of limits | antiderivative found (rungs 1-11) | `F(b) - F(a)` with one-sided limits at singular endpoints (limits-engine hand-off, 10.3); region must contain `[a, b]` or the integral is split at excluded points |
| Even / odd | `f(-x) = f(x)` / `f(-x) = -f(x)` (hash-cons test of `f(x)` vs `f(-x)`) over `[-a, a]` | `2 integral(0..a) f` / `0` (odd, **provided convergent**) |
| Periodicity | `f(x + T) = f(x)` over `[a, a + n T]` | `n integral(0..T) f`; with symmetry `T/2` reductions |
| Reflection | `integral(0..a) f(x) = integral(0..a) f(a - x)` | enables `sin/(sin+cos)`-type closure; uses linear solve |
| Substitution of limits | `x = a + b - t`, `x = 1/t`, `x = e**t`, `x = tan t` | maps to a catalog leaf (Beta/Gamma, Gaussian, Wallis families) |
| Catalog definite leaf | flat match with bounds class (`0..inf`, `-inf..inf`, `0..1`, `0..pi/2`) | direct value from P07.C02-C06, C08-C09, C17-C20 |
| **Frullani** | `integral(0..inf) (F(a x) - F(b x))/x dx` with `F` continuous, `F(0)`, `F(inf)` finite | `(F(0) - F(inf)) ln(b/a)`; sign and the `(F(inf) - F(0)) ln(a/b)` convention are fixed by the leaf; example, *checked*: `F = e**(-t)`, `a = 1`, `b = 3` gives `ln 3 = 1.098612` |
| **Feynman / Leibniz** | integrand `f(x, a)` with a derivative-in-`a` family that integrates in closed form | solve `I'(a) = integral(c..d) (df/da) dx` (derivative GST for `df/da`, rungs 1-12 for the new integral), integrate in `a`, fix the constant by a limit (`a -> inf` or a known value). Example, *checked*: `I(a) = integral(0..inf) (sin x / x) e**(-a x) dx`, `I'(a) = -1/(1 + a**2)`, `I(inf) = 0` so `I(a) = atan(1/a)`; `I(1) = pi/4 = 0.785398` |
| Differentiation under the integral sign (as a *derivative* request) | `d/da integral(c(a)..d(a)) F(a, x) dx` | Leibniz rule with variable limits (10.1) |

Feynman parameter differentiation is a **budgeted search**: the planner tries at most `feynman_params` (target 3) candidate parameterizations (a multiplicative constant, an exponent, a damping factor `e**(-a x)`), each verified by the final stamp. A failed parameterization costs only its trial; none is ever reported as a result.

## 7.12 Improper integrals, convergence tests, principal values

Region stage C classifies each request's **singular set**: infinite bounds, endpoint singularities (zeros of the denominator, `ln` at 0), interior singularities. Each improper integral is the limit definition `integral(a..b) f = lim_(c->a+) integral(c..b) f` (container row "Improper integral, singular endpoint"), executed as **`[F(b-) - F(a+)]` through the limits engine** whenever an antiderivative exists, else decided by tests:

| Test (catalog P07.C11 row) | Used when |
| :--- | :--- |
| `p`-test: `integral(1..inf) x**(-p)` converges iff `p > 1`; at 0 iff `p < 1` | power-like behavior (asymptotic leading term from the **series engine**, 10.4) |
| logarithmic `p`-test: `integral(2..inf) dx/(x (ln x)**p)` iff `p > 1` | `ln`-corrected tails |
| comparison and **limit comparison** with a known benchmark | positive integrands |
| absolute convergence implies convergence | tried first; `Absolute` stamp |
| **Dirichlet / Abel** (oscillatory times monotone-to-0 / bounded monotone) | `sin(x)/x`-type: result `Conditional`; tail bound for monotone decreasing `g` the tail satisfies `|integral(X..inf) g(t) sin t dt| <= 2 g(X)` (`2/X` for `sin t / t`), a *rigorous* error bound for truncated evaluation |
| radial test in `R**n` | multiple improper integrals |
| Euler integrals (`Mellin`-type strip conditions `0 < Re s < 1`) | strip of convergence is returned with the value |

A **Divergent** classification returns `ConvKind::Divergent` and error `E16002` (or `+inf`/`-inf` when the integrand has constant sign and the user asked `allow_infinite = 1`). **Conditionally convergent** results carry `ConvKind::Conditional`; they are **not** reinterpreted as principal values or Abel sums unless the request says so.

**Principal value / finite part** (`IstReqKind::PrincipalValue`, `FinitePart`; P07.C10 rows): requested explicitly (`PV integral(-1..1) dx/x = 0` while the improper integral diverges; catalog row "Cauchy PV is not an improper integral"). Method: symmetric excision `integral(a..c-eps) + integral(c+eps..b)` with an antiderivative (the log terms cancel analytically, example *checked*: `PV integral(-1..2) dx/x = ln 2`), or the residue hand-off for contour-derived values, or Hunter/subtraction quadrature (7.15). The Hadamard finite part uses the catalog relation `f.p. integral f/(x-c)**2 = d/dc PV integral f/(x-c)`.

## 7.13 Multiple integrals, line and surface integrals

| Step | Rule |
| :-: | :--- |
| 1 | **Fubini-Tonelli check**: `f >= 0` measurable (Tonelli, iterated integral always defined) or `integral |f| < inf` (Fubini); the absolute integral is itself a sub-request (planned or bounded). If neither is shown, the plan reports `FubiniUnproved` and **does not reorder** the integration; it may still evaluate the iterated integral in the given order. |
| 2 | **Order selection**: choose the variable order minimizing ladder cost (9.2): the innermost integral should reach a table leaf; bounds that depend on other variables fix a partial order (triangular regions); symmetric regions use symmetry reduction. |
| 3 | **Change of variables** `x = g(u)`: `integral_D f(x) dx = integral_U f(g(u)) |det J_g(u)| du`, `det J` from the derivative GST (matrix-calculus rows), absolute value tracked; catalog coordinate systems (polar, cylindrical, spherical, hyperspherical, elliptic, parabolic, oblate spheroidal, generalized polar) are P07.C12 rows applied by flat match on the **region description** (`x**2 + y**2 <= R**2` -> polar). Example, *checked*: ellipse `x**2/a**2 + y**2/b**2 <= 1` with `x = a r cos t`, `y = b r sin t`, `dx dy = a b r dr dt`, area `= pi a b = 18.849556` for `a = 2`, `b = 3`; unit disk `integral (x**2 + y**2) = pi/2`. |
| 4 | **Line / surface / volume integrals**: parameterization -> `Parametric Integration` rule; vector theorems (Green, Stokes, divergence) are P07.C13 rows used to **replace** a hard integral by an easier one when the field is closed/conservative (exactness test, 4.6). |
| 5 | **Matrix and tensor valued** (P02.C07, P05.C02-C05): elementwise integration, matrix-exponential and Lyapunov/Sylvester forms by table; `$einsum` over a continuous index is a `Multiple` request. |
| 6 | Numeric: nested adaptive for `d <= 3`, Genz-Malik cubature `d <= 7`, quasi-Monte Carlo (Sobol, deterministic seeds) above (7.15). |

## 7.14 Contour and residue hand-off (rung 14)

Candidates: `integral(-inf..inf)` or `integral(0..2 pi)` of a **rational** or **meromorphic** integrand (class `R`, or class `T` after `z = e**(i x)`); Fourier-type `integral e**(i k x) R(x) dx` (Jordan lemma conditions); keyhole forms for `x**(s-1) R(x)` on `(0, inf)`; P07.C10 contour-derived rows. The IST **chooses the contour** (semicircle closing, unit circle, keyhole, indentation for PV), proves the **arc vanishes** (degree-difference test `deg Q - deg P >= 2`, or Jordan with `k > 0`) and then passes the *closed* problem to the residue engine (10.6), which returns the residue sum; the IST multiplies by `2 pi i` (and `1/2` for PV indentations) and verifies. Example, *checked*: `integral(-inf..inf) cos(x)/(1 + x**2) dx = 2 pi i Res_(z=i) e**(i z)/(1 + z**2) = pi/e = 1.155727`.

## 7.15 Numerical fallback ladder (rung 17)

Reached when no closed form exists, the wish is `Value`, or the cost model prefers it. The ladder selects the **method class and the error target**; the **method choice among concrete rules** is delegated to the functional-approximation tree (10.7), which is the owner of nodes, weights and error terms (the P07.C14 rows are the catalog it draws from).

| Level | Method | Chosen when | Error control |
| :-: | :--- | :--- | :--- |
| N0 | closed form evaluated | exists | exact (stamp inherited) |
| N1 | series term-by-term / asymptotic (series engine) | analytic integrand, radius covers the interval | tail bound from the series engine |
| N2 | fixed Gauss-Legendre (or Clenshaw-Curtis), panel doubling | smooth, finite interval | difference of consecutive panelings |
| N3 | adaptive Gauss-Kronrod (G7-K15, QUADPACK-style bisection with epsilon-algorithm extrapolation) | general finite interval, mild singularities | `|K15 - G7|` local estimate, global sum |
| N4 | double-exponential: tanh-sinh (finite, endpoint singularities), exp-sinh / sinh-sinh (semi-/doubly infinite) | endpoint or algebraic/log singularities | level-to-level difference |
| N5 | oscillatory: Filon/Levin or sine/cosine (Ooura) quadrature; transform-engine hand-off for pure Fourier/Laplace/Hankel forms | `sin/cos(omega x) g(x)` on infinite range | extrapolation of partial integrals between zeros |
| N6 | Cauchy PV: singularity subtraction, symmetric pairing, or Hunter rules | `PrincipalValue` request | estimate of the subtracted remainder |
| N7 | multidimensional: nested adaptive (`d <= 3`), Genz-Malik (`d <= 7`), (quasi-)Monte Carlo above | `Multiple` | cubature difference, or MC standard error with the **seed stated** |

Worked decision, *checked*: `integral(0..1) x**x dx` (catalog: `x**x` is non-elementary, series `sum_(n>=1) (-1)**(n+1) n**(-n)`): the series hand-off gives `0.783430510712` (30 terms), tanh-sinh/adaptive Simpson gives `0.783430510714`; a 5-point Gauss-Legendre single panel gives `0.783110`, two panels `0.783353`, whose difference `2.4e-4` is the honest error estimate that forces refinement (N2 is accepted only when the estimate meets `tol`). Numeric results are stamped `Quadrature`, carry `err_bound` and `err_is_rigorous = 0` unless a proved estimate exists (series tail, Dirichlet tail bound).

---

# 8. COMPOSITION, DOMAINS, CONSTANTS & VERIFICATION

## 8.1 Result composition over the tree

| Combinator | Value / form | Region | Constant policy | Convergence |
| :--- | :--- | :--- | :--- | :--- |
| `c * f` | `c * F` | region of `F` | same | same |
| `f + g`, `f - g` | `F +- G` | **intersection** of regions | one constant | both converge, or combined antiderivative limit (7.2) |
| substitution `u = g(x)` | `H(g(x))` | `g^(-1)(region of H)` intersected with the domain of `g` | same | maps through limits |
| parts | `u v - integral(v du)` | intersection | one constant | boundary term `[u v]` must exist (definite) |
| partial fractions | sum of term antiderivatives | intersection of term regions (all poles excluded) | **per component** (log terms) | per-pole principal behavior |
| piecewise integrand | sum over pieces | union of pieces joined at breakpoints (continuity of `F` checked) | one constant per connected component | per piece |
| definite `[a, b]` | `F(b) - F(a)` | requires `[a, b]` inside one component or splits | none | endpoint limits |

## 8.2 Domains, singularities, branch cuts

Every result carries an **`IstRegion`**: a sorted union of intervals. Sources of excluded points: zeros of denominators, `ln` of non-positive arguments, `sqrt` of negative radicands, leaf `DomainGuard`s (`|x| < a`, `x > 1`), `tan`/`sec` poles, branch cuts of `asin`, `acosh`, `ln` of complex arguments. For example `1/x -> ln|x| + C` is valid on `(-inf, 0)` and `(0, inf)` **separately**; `acosh(x)` forms on `x > 1`; `atanh` forms on `|x| < 1`. A definite request whose bounds straddle an excluded point is **not** evaluated by `F(b) - F(a)`: the planner splits there and treats the singular point as an improper endpoint (7.12), or raises `E16002`. Complex outputs record `complex_branch = 1` and the principal-branch convention of the underlying `ln`/`sqrt`/`asin` leaf.

## 8.3 Constant-of-integration policy

| Policy | Meaning | Default for |
| :--- | :--- | :--- |
| `Symbolic` | one symbol `C` appended to the whole result | indefinite request over one connected component |
| `PerComponent` | one independent constant per connected component of the region (`ln|x| + C1` on `x<0`, `+ C2` on `x>0`) | results whose region is disconnected (`1/x`, `tan`, rational with real poles) |
| `Zero` | choose the antiderivative with `F(x0) = 0` at a stated anchor | `Anchored` requests, potential recovery for WUBE (container section 10.5) |
| `Anchored` | `F(a) = F0` for user-supplied `(a, F0)` | initial-value style requests |
| `NoneDefinite` | definite/improper results have no constant | definite, improper, PV |

The catalog texts carry `+ C`; the IST **strips** the literal `C` from the leaf program at instantiation and re-attaches it according to this policy, so `x**2/2 + C` and an anchored `x**2/2` come from the same leaf. Constants from sub-results are merged (`C1 + C2 -> C`) only within one component. `Symbolic` constants are named per request to avoid capture across a function body.

## 8.4 Verification stamps (soundness contract)

**Contract:** a closed form leaves Stage E only with a stamp other than `Unverified`.

| Stamp | How it is earned | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with all guards satisfied and constants bound | catalog trust (the catalog itself is differentiated back by the build-time test, 18.4) |
| `Differentiated` | derivative-GST hand-off `d/dx F` is simplified (canonicalizer + hash-cons equality + the equality marker) to the canonical integrand | symbolic proof on the region (modulo the derivative engine's own rules) |
| `SpotChecked` | derivative not provably equal after simplification: `n_points` points drawn **deterministically** (seed = hash(node id, plan hash)) inside the region, avoiding a margin around excluded points; `|dF/dx - f| <= tol_stamp * max(1, |f|)` by Richardson-extrapolated central difference | numerical evidence only (target `n_points = 16`, `tol_stamp = 1e-9` for `f64`) |
| `Quadrature` | definite/improper values compared with an independent quadrature (G7-K15 at the same tolerance), or produced by one | value correct to `err_bound` |
| `ProvenNone` | `NonElementaryProven` status with the cited proof row | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

A **stamp failure** (derivative mismatch beyond `tol_stamp`, or two quadratures disagreeing) discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16003` (never in a wrong answer). Stamp checks are independent per result and run as parallel tasks. The five standard checks used by the worked examples (section 17) all pass: antiderivative differences below `1e-9` for the rules `x e**(x**2)`, `(2x+3)/(x**2+3x+5)`, `sin**2`, `x**2 e**x`, `e**x sin x`.

## 8.5 Branch-sensitive identities

Identities valid only on a branch are stored as **branch-guarded rewrites**: `ln(a b) = ln a + ln b` requires `a b > 0`; `sqrt(x**2) = |x|`; `asin(sin x) = x` on `[-pi/2, pi/2]`; `atan(tan x)`. The canonicalizer does **not** apply them unguarded; the guard becomes part of the region. Two different elementary antiderivatives that differ by a constant on one component (`atan(x)` vs `-acot(x)`, `asin(x)` vs `-acos(x)`, `ln|sec x + tan x|` vs `-ln|sec x - tan x|`, `sin**2 x` vs `-cos(2x)/2`, the catalog's own `= ` alternatives) are **equivalent results**; the verify step compares derivatives, not forms.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Memoized integral DAG**: results are cached by hash-cons id of `(integrand, variable, bounds, region constraints, wish, tol)` in `IntegMemoCache` (container L0 per-lane / L1 shared sharded); a repeated sub-integral (the same `integral cos(x)**2` reached from two parents) is planned once.
- **Hoisting** of loop-invariant requests (4.4); **vectorization** of a parametric request over loop iterations (one quadrature kernel over a parameter vector).
- **Common antiderivative sharing**: several definite requests on the same integrand with different bounds share one antiderivative (`F` planned once, `F(b) - F(a)` evaluated per request).
- **Dead request elimination**: a request whose result is unused or whose region proves a zero (`odd` over a symmetric interval, zero-width interval) is removed.

## 9.2 Cost model and method dispatch

The planner estimates, per rung, the **expected cost** `cost(r) = c_match(r) + P_pass(r) * (cost of the rest) + c_verify(r)`; the ladder order of 7.1 is the default because `c_match` grows along it. The dispatch decision that matters is **symbolic versus numeric**:

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| exact table hit, any wish | `Table` | `O(1)` |
| definite, `Value` wish, smooth, finite interval, `tol >= 1e-8` | numeric first (N2/N3), no symbolic search | quadrature with `~15-50` evaluations is cheaper than a ladder with a derivative verification |
| definite with endpoint singularity or infinite range, `Value` wish | rungs 12 and catalog definite leaves first (Gaussian, Beta/Gamma, Frullani), then N4/N5 | the closed forms are single table hits; quadrature needs DE rules |
| definite, `Symbolic`/`Both` wish | full ladder | a closed form is required |
| indefinite, `Value`/`Both` wish (numeric antiderivative on a grid) | full ladder if the integrand is elementary-class (R1-R5), else cumulative quadrature | `Elementary` implies a cheap evaluable form |
| loop-variant parametric request, many iterations | closed form in the parameter if any; otherwise one vectorized kernel | amortizes the search |
| `ElemStatus = NonElementaryProven` | special-function form if the catalog has one, else quadrature | never search a proved-negative space |
| `Undecided` after `ladder_budget` | quadrature if allowed, else `E16001` | budget exhausted |

The scheduler's **default budgets** (*target*, not measurements): ladder budget 256 rung applications and 5 ms planning wall time per request on a worker lane; `subst_budget` 8; `parts_depth` 6; `feynman_params` 3; `tower_max` 3; `reduction_unroll` 32; `n_points` 16; hand-off wait deadline 50 ms before the plan proceeds without that rung (`E16008` recorded only if the rung was mandatory). Exceeding the *ladder or wall* budget raises `E16007` and leaves the numeric fallback available.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consed sub-integrands are shared across requests. Before planning each integrand the **simplifier** performs only integrand-preserving rewrites: constant folding, `x**1 -> x`, `x**0 -> 1`, power combination, cancellation of common factors in rational integrands (gcd), expansion of low-degree products when it creates table hits, factorization when it creates a `G` fusion. Every rewrite is **region-aware** (cancelling `(x-1)` in `(x**2-1)/(x-1)` removes a point from the integrand's domain but not from the integral on an interval containing 1: the simplifier records a **removable singularity** note and the region keeps the point as a hole of measure zero, so a definite integral across it is allowed).

---

# 10. CROSS-ENGINE HAND-OFFS

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow one protocol:

```vetra
$struct: IstHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # IstPeer: 0 Deriv, 1 PartialFractions, 2 Limits, 3 Series, 4 Transform, 5 Residue, 6 FuncApprox, 7 Solve, 8 FactorExpand, 9 Matrix
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16008; 0: the rung is simply skipped
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache for the next one. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals (same incremental rule as the GST, section 9 there). Peer sibling engines are written in parallel; their file names below follow the `<catalog>-shadow-tree-engine.md` convention and are **PENDING CONVENTION** until those files exist.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md) |
| 1 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../limits/limits.md) |
| 3 | Series engine | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) |
| 4 | Transform engines | [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md) (+ inverse and Z siblings) |
| 5 | Residue engine | [`residues-shadow-tree-engine.md`](../residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../residues/residues.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../../math/functional-approx/functional-approx.md) |

## 10.1 Derivative GST: verification by differentiation, and the Leibniz rule

**Direction 1 (IST asks).** *Verify an antiderivative*: `F` is differentiated and compared to the integrand; the derivative GST is also asked for `g'` in substitution detection (7.3) and for `d f / d a` in Feynman differentiation (7.11).

```vetra
$struct: DerivRequest { u32 expr; u32 var; u8 order; IstRegion region; u8 want_simplified; u64 tc; }
$struct: DerivReply   { u32 deriv; IstRegion domain; u64 plan_hash; u8 status; }      # status: 0 ok, 1 no rule (opaque), 2 non-differentiable point set
$struct: VerifyRequest { u32 F; u32 f; u32 var; IstRegion region; u8 n_points; u64 seed; f64 tol; }
$struct: VerifyReply  { u8 verdict; f64 max_rel_err; u8 n_points_used; }               # verdict: 0 Equal (symbolic), 1 EqualNumeric, 2 NotEqual, 3 Unknown
```

`verify` is implemented on the derivative side by `GstAsyncService.eval_plan` (`$eval` path) for text forms or `GradShadowBuilder.build` for AST forms; the symbolic comparison is `canonicalize(d/dx F) == canonicalize(f)` by hash-cons id; if that is inconclusive the reply is `EqualNumeric` from the deterministic point sample. The IST maps `Equal` to stamp `Differentiated`, `EqualNumeric` to `SpotChecked`, `NotEqual` to *discard and continue the ladder*, `Unknown` to `Unverified` (publish only if allowed).

**Direction 2 (the GST asks).** An integral inside a differentiated function is differentiated by the **Leibniz integral rule**; the GST treats `integrate(...)` as a `Structural` node and calls

```vetra
$struct: LeibnizPlan {
    u32 inner_request;         # request for integral(c..d) dF/dp dx  (planned by the IST like any request)
    u32 upper_term; u32 lower_term;   # F(d(p), p) * d'(p)  and  F(c(p), p) * c'(p)  as expressions (0 if bound constant)
    u8  conditions_ok;         # 1: certificate below holds
    u8  certificate;           # 0 continuous on a closed rectangle, 1 dominated convergence (uniform bound found), 2 uniform convergence of the improper integral, 3 none
}
```

`d/dp integral(c(p)..d(p)) F(x, p) dx = F(d, p) d' - F(c, p) c' + integral(c..d) dF/dp dx`, valid when `F` and `dF/dp` are continuous on the closed region (finite bounds) or when a **dominating integrable majorant** / uniform convergence is shown (improper bounds). If `certificate = 3` the IST returns `conditions_ok = 0` and the GST must use a numeric derivative, flagged. Example, *checked*: `I(a) = integral(0..1) x**a dx = 1/(a+1)`; `I'(2) = integral(0..1) x**2 ln x dx = -1/9 = -0.111111`. The IST exports its `FunctionIntegSummary.depends_on_param` so the GST knows which `$param` fields a request depends on.

## 10.2 Partial-fractions engine (rational integrands)

```vetra
$struct: PfRequest {
    u32 numer; u32 denom;          # polynomial handles over Q(params)
    u32 var; u8 field;             # 0 real form (atan/ln of real quadratics), 1 complex (linear factors over the splitting field)
    u8 hermite_first;              # 1: return rational part + squarefree-denominator remainder (Hermite) before decomposing
    u8 want;                       # 0 decomposition, 1 integration terms (coefficients only; the IST builds the antiderivative)
}
$struct: PfTerm  { u8 kind; u32 coeff; u32 root_or_quad; u16 power; }     # kind: 0 A/(x-r)^k, 1 (Bx+C)/(x^2+px+q)^k, 2 polynomial part
$struct: PfReply { u32 rational_num; u32 rational_den; $arr[PfTerm] terms; $arr[u32] residue_coeffs; IstRegion poles_excluded; u8 status; }
```

The IST integrates the returned terms (7.8), takes the **excluded poles as the region**, and verifies by differentiation. Failures (`status != 0`: non-factorable over the coefficient field, degree over `pf_degree_max`) fall to the Euler/series/numeric rungs. Class-`R` results from Euler and Weierstrass substitutions use the same call.

## 10.3 Limits engine (improper integrals, convergence)

```vetra
$struct: LimitRequest { u32 expr; u32 var; u8 point_kind; f64 point; u8 side; u64 tc; }    # point_kind 0 finite, 1 +inf, 2 -inf; side 0 both, 1 right (a+), 2 left (a-)
$struct: LimitReply   { u8 kind; u32 value; u32 leading_coeff; i32 leading_exp; u8 rigorous; u8 status; }  # kind 0 finite, 1 +inf, 2 -inf, 3 does not exist, 4 oscillating bounded
```

Used for: endpoint values `F(a+)`, `F(b-)`, `F(+-inf)` of an antiderivative (the improper-integral value); the `f(0)`, `f(inf)` of Frullani; the **asymptotic order** `f(x) ~ c x**e` for the `p`-test and limit-comparison test (`leading_coeff`, `leading_exp`); resolution of removable singularities in 9.3. A `kind = 3` (does not exist) on an endpoint of an antiderivative means the improper integral **diverges or only has a PV**: the IST decides between `E16002` and `PrincipalValue` by the request kind.

## 10.4 Series engine (term-by-term integration, asymptotic evaluation)

```vetra
$struct: SeriesRequest { u32 expr; u32 var; f64 center; u8 want; u16 order; f64 tol; IstRegion region; }   # want 0 Taylor, 1 Laurent, 2 asymptotic at infinity, 3 Puiseux leading term
$struct: SeriesReply   { u32 coeff_program; f64 radius; f64 tail_bound; u8 tail_rigorous; u32 leading_coeff; i32 leading_exp; u8 status; }
```

Uses: (a) **term-by-term integration** `integral sum a_n x**n = sum a_n x**(n+1)/(n+1)` valid on the **open disc of convergence** and on compact sub-intervals (uniform convergence); the IST integrates the coefficient program and intersects the region with `|x - center| < radius`; (b) evaluation of `integral(0..1) x**x dx = sum_(n>=1) (-1)**(n+1) n**(-n)` style series (alternating tail bound `|R_N| <= a_(N+1)` is rigorous); (c) asymptotic leading term for convergence tests; (d) series stamping when a closed form is unavailable (a rigorous tail bound gives `err_is_rigorous = 1`).

## 10.5 Transform engines (integral transforms as integrals)

```vetra
$struct: TransformRequest { u8 kind; u32 expr; u32 var; u32 tvar; IstRegion strip; u64 tc; }
# kind: 0 Laplace, 1 Fourier, 2 InvFourier, 3 InvLaplace, 4 Mellin, 5 Hankel(order nu), 6 Z, 7 InvZ
$struct: TransformReply   { u32 expr; IstRegion strip_of_convergence; u8 status; }
```

An integral whose shape is a **transform kernel** (`integral(0..inf) f(t) e**(-s t) dt`, `integral e**(-i w t) f(t) dt`, `integral(0..inf) x**(s-1) f(x) dx`, `integral(0..inf) f(x) J_nu(k x) x dx`) is **handed to the matching transform engine**, which has its own frozen table and returns the result with its **strip of convergence** (e.g. Mellin of `1/(1+x)`: `0 < Re s < 1`, catalog row P07.C11). The relation is two-way: the transform engines call the IST for the *defining integral* of a transform when their tables miss (`TransformTable` rung); the IST never calls a transform engine for an integral that engine produced from the IST in the same plan (cycle guard on `request_id` chains, depth 2).

## 10.6 Residue engine (closed contours, real integrals)

```vetra
$struct: ResidueRequest { u32 f; u32 var; u8 contour; u32 param; u8 want; u64 tc; }
# contour: 0 upper semicircle, 1 lower semicircle, 2 circle |z| = param, 3 keyhole (branch cut on [0, inf)), 4 rectangle, 5 indented (PV)
# want: 0 residue sum inside the contour, 1 individual (location, order, residue)
$struct: ResidueReply { $arr[(f64, f64)] pole_re_im; $arr[u16] order; $arr[u32] residue_expr; u32 inside_sum; u8 status; }
```

The IST **owns the contour decision and the arc-vanishing proof** (`deg Q - deg P >= 2`; Jordan's lemma for `e**(i k z) R(z)` with `k > 0`; the keyhole conditions `0 < Re s < 1` for `x**(s-1)/(1+x)`), builds the closed problem, and asks the residue engine only for poles and residues (catalog [`residues.md`](../residues/residues.md)). The real integral is `2 pi i * inside_sum` (times `1/2` for the indentation on a pole **on** the real axis, which gives the PV). Result stamped `Quadrature` against an independent numeric evaluation, or `SpotChecked` for improper tails.

## 10.7 Functional-approximation tree (numerical quadrature, error target)

```vetra
$struct: QuadRequest {
    u32 kernel;                    # evaluable integrand (a plan handle; the IST never ships source to the peer)
    u8 bounds_kind;                # 0 finite, 1 semi-infinite, 2 doubly infinite, 3 multi-dimensional box/region
    f64 lo; f64 hi; u8 dim;
    f64 tol_abs; f64 tol_rel;      # the ERROR TARGET: the IST sets it; default tol_rel = 1e-10 (symbolic cross-check), user tol otherwise
    u8 regularity;                 # 0 smooth, 1 endpoint singular (algebraic/log), 2 oscillatory (omega in aux), 3 discontinuous at known points, 4 periodic
    f64 aux;                       # omega for oscillatory, period for periodic
    u32 eval_cost_hint;            # relative cost of one kernel evaluation (VIR cost units), from the callee summary
    u32 max_evals;                 # budget
    u64 seed;                      # deterministic seed (Monte Carlo)
}
$struct: QuadReply { u32 method_leaf; u32 scheme_handle; f64 estimate; f64 error_estimate; u32 evals; u8 rigorous; u8 status; }
```

The functional-approximation tree owns the **method choice among concrete rules** (the P07.C14 rows: Gauss-Legendre/Kronrod, Clenshaw-Curtis, Romberg, tanh-sinh, Gauss-Laguerre/Hermite, Filon, Genz-Malik, Sobol) and their nodes/weights/error terms; the IST owns the **target** (`tol_*`, derived from the wish and, for cross-checks, from the closed form's `err_bound`), the **regularity hints** (from Region stage C: endpoint singularities, oscillation frequency, breakpoints it already split at) and the **independent verification** of the returned estimate (a second rule of a different family, N3 vs N4). The reply's `error_estimate` is recorded in `IntegResult.err_bound`; `rigorous = 1` only when the peer reports a proved bound.

## 10.8 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of a predicate / of `g'` | breakpoints for piecewise integrands, critical points of a substitution, bound intersections for multiple integrals |
| Factor/expand engine | factorization over `Q(params)` | denominators for class `R`, Euler substitution parameters, creation of `G` fusions |
| Matrix engine | `det J`, matrix exponential, Lyapunov/Sylvester solve | change of variables Jacobians, P05.C05 matrix-valued integrals |

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `integ_summary(def_id, typed_ast_hash, integral_tree_sha)`. A callee used as an integrand is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; recursion iterates `depends_on_param` to a fixed point (monotone, finite lattice).
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's IST, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; an **Integral Tree epoch/SHA change** (new or patched rule) invalidates exactly the ISTs that used a changed leaf (the IST records `rule` ordinals; the patch lists retired ordinals); a **peer SHA change** (10) invalidates the plans that used that peer's rules.
- **Cache keys** include the Integral Tree SHA-256 and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one IST per instantiation; rule programs are shared through the Integral Tree's hash-consing, so N instantiations cost N small arrays, not N rule compilations.
- **Stale numeric results**: a plan that fell to quadrature records its tolerance and seed; changing either invalidates only that plan.

---

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, depends_on_param, plan handles
    ClassIntegSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params }
for each $ppl P:
    stages = P.stage_list
    for each stage with a request: plan with the stage's own IST; edges propagate regions/units only
```

A method whose requests are symbolic in `$param` fields can be **differentiated analytically** by the GST (Leibniz plan, 10.1) instead of by quadrature of a derivative, which is the main synergy: `d/da integral e**(-a x**2) dx` is `-integral x**2 e**(-a x**2) dx`, itself a Gaussian-moment table hit, not a numeric derivative of a numeric integral. Classes that expose `energy`, `potential`, `action` or `normalization` methods (common in physics/ML code) are scanned for **potential recovery**: a method whose integrand is a gradient field (exactness test) is replaced by its scalar potential (container section 10.5, consumed by the Weights Update & Backpropagation Engine, [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)).

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `ist_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `ist_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `ist_region` | `(request_id)` | matched integrand | no |
| `ist_rung[k]` | `(request_id, technique, attempt)` | region; sub-request results | no |
| `ist_handoff[e]` | `IstHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `ist_verify` | `(result_id)` | closed form; derivative hand-off | no |
| `ist_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `ist_plan` | `(def_id, request, wish, tol, O)` | verified results | no |
| `ist_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `Parts` and `Weierstrass` on a trig product) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per Integral Tree SHA |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16007` with `queue_full` detail), never unbounded growth. Hand-off tasks use their own bounded ring per peer.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, Integral Tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic quadrature (N3)** while the symbolic plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `INTEG_*` opcode group (PENDING CONVENTION: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`, the GST proposes `0x70..0x7F`; this spec proposes `0x80..0x8F` for `INTEG_EVAL_CLOSED`, `INTEG_BOUNDS`, `INTEG_PIECE`, `INTEG_LIMIT_LO`, `INTEG_LIMIT_HI`, `INTEG_QUAD_GK`, `INTEG_QUAD_DE`, `INTEG_REDUCE`, `INTEG_REGION_GUARD`, `INTEG_CONST`).
- **Tier-2**: stencils for `INTEG_QUAD_GK` (G7-K15 panel kernel, copy-and-patch) and `INTEG_EVAL_CLOSED`.
- **Tier-3**: closed forms enter the sea-of-nodes graph, so vectorization, LICM, strength reduction and escape analysis apply; quadrature kernels are vectorized across panels and parameter vectors.
- **Deopt**: a guard on region membership (`INTEG_REGION_GUARD`) that fails (the evaluation point left the validity region) raises `$deopt` to Tier-1, which evaluates the other piece / the quadrature fallback; the plan is re-specialized in the background.

## 12.6 Determinism

IST node numbering is the AST id; region dense indices are assigned in post-order; sets are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `IstTechnique` value among *verified* results, then smallest expression node count, then hash-cons id), never by completion order; spot-check points and Monte Carlo streams come from a **deterministic PRNG seeded by (node id, plan hash)**. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, QUADRATURE KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [bounds]) -> value` (closed form, evaluated) or a quadrature kernel; for `Symbolic` wishes also the expression handle | region guard (`INTEG_REGION_GUARD`) and error `E16002`/`E16004` on violation |
| Derivative GST | `LeibnizPlan` and summaries (10.1) | `conditions_ok` certificate |
| Weights Update & Backpropagation Engine | scalar potentials / energies / actions recovered from gradient fields | `Zero` or `Anchored` constant policy stated |
| Symbolic algebra / simplifier | expression handle + region + const policy + stamp | stamp is never upgraded |
| `$std::advmath` integration solvers | quadrature plans with error target | `err_bound`, `err_is_rigorous`, seed |
| Documentation / query tooling | the technique trail (`--emit=integ-trace`) | deterministic order |

## 13.2 VIR `integ.*` group (PENDING CONVENTION)

`integ.eval_closed`, `integ.piece` (piecewise by region), `integ.bounds` (substitution of limits with one-sided limit), `integ.limit_lo/hi`, `integ.quad_gk` (adaptive G7-K15), `integ.quad_de` (tanh-sinh / exp-sinh), `integ.reduce` (recurrence loop for symbolic `n`), `integ.region_guard`, `integ.const` (constant-policy binding). These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*` group.

---

# 14. PUBLIC API (`$std::tree::integral::shadow`)

```vetra
at $env:$path::$default <- "std.tree.integral" get { "IntegralTree", "RuleRef", "IntegEmitter", "IntegMemoCache", "QuadratureFallback", "ExprDag" }

$struct: IstConfig {
    $field: u32 max_region_nodes;          # safety cap, default 4_194_304
    $field: u32 inline_budget;             # callee inline threshold (VIR cost units)
    $field: u16 ladder_budget;             # rung applications per request (default 256, target)
    $field: u8  parts_depth;               # integration-by-parts depth cap (default 6)
    $field: u8  subst_budget;              # substitution candidates per request (default 8)
    $field: u8  tower_max;                 # Risch tower height (default 3)
    $field: u8  feynman_params;            # parameterizations tried (default 3)
    $field: u8  n_points;                  # spot-check points (default 16)
    $field: f64 tol_stamp;                 # spot-check tolerance (default 1e-9)
    $field: u8  strict;                    # 1 = domain/convergence uncertainty is an error
    $field: u8  allow_numeric_fallback;    # quadrature when the symbolic ladder fails
    $field: u8  allow_unverified;          # 1 = publish Unverified closed forms (flagged, never cached in L1)
    $field: u8  allow_infinite;            # 1 = divergent constant-sign integrals return +-inf instead of E16002
    $field: u8  numeric_first;             # 1 = enable the numeric-first rule of 9.2
    $field: u32 lanes_pow2;                # 2^k matching lanes
    $field: u32 max_eval_text_bytes;       # $eval text cap
}

$cls: "IstRuleAutomaton" {                 # compiled RegexSet of transitions
    $static $method: "compile"(&IntegralTree tree, &RegexLimits limits) -> $handle[Result[$own IstRuleAutomaton, IstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];                                                                      # RegexSet.matches
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "IntegralShadowTree" {               # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[IstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"region_of"($self_ref, u32 request_node) -> &IstRegion;
    $mtd:"summary"($self_ref) -> &FunctionIntegSummary;
}

$cls: "IstBuilder" {
    $static $method: "new"(&IntegralTree tree, &IstRuleAutomaton automaton, IstConfig cfg) -> IstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[IntegralShadowTree, IstError]];       # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[IntegralShadowTree, IstError]];             # regex lexer path
}

$cls: "IstPlanner" {
    $static $method: "new"(&IntegralTree tree, &IstPeers peers) -> IstPlanner;
    $async $mtd:"plan"($self_ref, &IntegralShadowTree ist, u32 request_node, IstWish wish, f64 tol, u64 tc) -> $handle[Result[IntegPlan, IstError]];   # stages D-E
}

$struct: IstPeers {                        # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle partial_fractions; $field: $handle limits; $field: $handle series;
    $field: $handle transform; $field: $handle residue; $field: $handle func_approx;
}

$cls: "IstEmitter" {
    $static $method: "new"(&IntegEmitter emitter) -> IstEmitter;
    $async $mtd:"emit_vir"($self_ref, &IntegPlan plan, u64 tc) -> $handle[Result[$buf[u8], IstError]];                        # integ.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &IntegPlan plan, u64 tc) -> $handle[Result[$buf[u8], IstError]];                   # Tier-1 INTEG_* ops
    $async $mtd:"emit_quad_kernels"($self_ref, &IntegPlan plan, u64 tc) -> $handle[Result[$arr[u32], IstError]];              # Tier-2/3 kernel ids
}

$cls: "IstAsyncService" {                  # query-cached async front
    $static $method: "start"(&IntegralTree tree, IstPeers peers, IstConfig cfg) -> IstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionIntegSummary, IstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, IstWish wish, f64 tol, u64 tc) -> $handle[Result[IntegPlan, IstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, IstWish wish, f64 tol, u64 tc) -> $handle[Result[IntegPlan, IstError]];  # $eval path, canonical-hash cached
    $async $mtd:"leibniz_plan"($self_ref, u32 request_node, u32 wrt, u64 tc) -> $handle[Result[LeibnizPlan, IstError]];          # called by the derivative GST
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                  # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> IntegPlanGuard;                                                                    # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> IstStats;
}

$cls: "IntegPlanGuard" {                   # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &IntegPlan;
}

$struct: IstStats { u64 functions; u64 requests; u64 phf_hits; u64 regex_candidates; u64 regex_verified; u64 handoffs; u64 handoff_timeouts;
                    u64 closed_forms; u64 quadratures; u64 stamp_failures; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `ist_request_lifecycle_fsm`

```vetra
$struct: $state_ist_unseen        { $id: 0; u64 def_id; }
$struct: $state_ist_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_ist_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_ist_region        { $id: 3; u32 requests; u32 singular_points; }
$struct: $state_ist_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_ist_awaiting      { $id: 5; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_ist_verifying     { $id: 6; u32 result_id; u8 stamp_kind; }
$struct: $state_ist_planned       { $id: 7; u32 n_results; u64 cost_estimate; }
$struct: $state_ist_emitted       { $id: 8; u64 plan_hash; }
$struct: $state_ist_stale         { $id: 9; u64 old_plan_hash; u32 pins; }
$struct: $state_ist_failed        { $id: 10; str error_code; u32 node; }

$stmac: ($name <- "ist_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_ist_unseen;

    $transition: ($from <- &$state_ist_unseen,      $to <- &$state_ist_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_ist_classifying; }
    $transition: ($from <- &$state_ist_classifying, $to <- &$state_ist_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_ist_matching; }
    $transition: ($from <- &$state_ist_matching,    $to <- &$state_ist_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_ist_matching; }
    $transition: ($from <- &$state_ist_matching,    $to <- &$state_ist_region,      $guard <- (all_levels_matched == true))     { $current_state <- &$state_ist_region; }
    $transition: ($from <- &$state_ist_region,      $to <- &$state_ist_planning,    $guard <- (region_done == true))            { $current_state <- &$state_ist_planning; }
    $transition: ($from <- &$state_ist_planning,    $to <- &$state_ist_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_ist_planning; }
    $transition: ($from <- &$state_ist_planning,    $to <- &$state_ist_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_ist_awaiting; }
    $transition: ($from <- &$state_ist_awaiting,    $to <- &$state_ist_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_ist_planning; }
    $transition: ($from <- &$state_ist_planning,    $to <- &$state_ist_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_ist_verifying; }
    $transition: ($from <- &$state_ist_verifying,   $to <- &$state_ist_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_ist_planning; }
    $transition: ($from <- &$state_ist_verifying,   $to <- &$state_ist_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_ist_planned; }
    $transition: ($from <- &$state_ist_planning,    $to <- &$state_ist_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_ist_failed; }
    $transition: ($from <- &$state_ist_planned,     $to <- &$state_ist_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_ist_emitted; }
    $transition: ($from <- &$state_ist_emitted,     $to <- &$state_ist_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_ist_stale; }
    $transition: ($from <- &$state_ist_stale,       $to <- &$state_ist_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_ist_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8129..E8140` ([`integral-tree-container.md`](./integral-tree-container.md) section 13.2: `IntegRuleNotFound` E8129, `IntegDomainViolation` E8130, `IntegDivergentIntegral` E8134, `IntegNoElementaryForm` E8139, ...) are *tree-lookup* errors and are carried unchanged inside `IstError` details; regex `E9290..E9299` (carried inside `IstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails. The IST's own errors use the assigned block **`E16001..E16008`**; the range `E16009..E16099` is **left unused** for later IST extensions.

> **PENDING CONVENTION**: `IstError` -> `E16001..E16008` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16001..E16008")
$enum: IstError : u16 {
    IstNoMethod,               # E16001: ladder exhausted (or ElemStatus Undecided / NonElementaryProven) with no closed form and numeric fallback disabled, or Opaque integrand without @integ_rule
    IstDivergent,              # E16002: improper integral proved divergent; or a definite request straddles a singularity that is not integrable
    IstVerifyFailed,           # E16003: every candidate result failed its verification stamp (derivative mismatch / quadratures disagree)
    IstDomainViolation,        # E16004: result evaluated outside its validity region, or a required domain/guard condition could not be established in strict mode
    IstConditionalConvergence, # E16005: only conditional convergence shown where absolute is required (Fubini unproved, linearity split, reordering), or PV/Abel summation not requested
    IstTextError,              # E16006: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    IstBudgetExceeded,         # E16007: ladder budget, wall-time budget, build-queue backpressure or region-size cap exceeded
    IstHandoffFailed           # E16008: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: IstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }       # rung = IstTechnique where the failure occurred (255 = n/a)
$struct: IstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| Symbolic wish, `Undecided` or non-elementary with no catalog special form | `E16001` |
| Integral of constant-sign integrand diverges (`integral(1..inf) dx/x`) | `E16002` (or `+inf` with `allow_infinite`) |
| `PV integral(-1..1) dx/x` requested as an ordinary improper integral | `E16002` (the PV request kind returns `0`) |
| Differentiated antiderivative differs from the integrand on the region | `E16003`; candidate discarded, ladder continues first |
| Evaluation point outside `IstRegion` at run time | `E16004` (`INTEG_REGION_GUARD`) |
| `strict` and an `(a > 0)`-type guard cannot be shown from the `$param` range | `E16004` at plan time |
| Sum of conditionally convergent pieces needs an unproved reordering | `E16005` |
| `$eval` text too long / un-lexable | `E16006` |
| 256 rung applications used without a verified result | `E16007` (numeric fallback still available) |
| Mandatory partial-fraction call timed out | `E16008` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { IstReqKind, IstNodeKind, IstMatchSource, IstTechnique, ElemStatus, ConstPolicy, IstStampKind, ConvKind, IstWish, IstFlag, IstError },
    $struct: { IstNodeHot, IstNodeCold, IstRegion, IstStamp, IntegStep, IntegResult, IntegPlan, FunctionIntegSummary, IstConfig, IstStats,
               IstHandoff, DerivRequest, DerivReply, VerifyRequest, VerifyReply, LeibnizPlan, PfRequest, PfTerm, PfReply, LimitRequest, LimitReply,
               SeriesRequest, SeriesReply, TransformRequest, TransformReply, ResidueRequest, ResidueReply, QuadRequest, QuadReply,
               IstErrorDetail, IstMatchError, IstPeers,
               $state_ist_unseen, $state_ist_classifying, $state_ist_matching, $state_ist_region, $state_ist_planning, $state_ist_awaiting,
               $state_ist_verifying, $state_ist_planned, $state_ist_emitted, $state_ist_stale, $state_ist_failed },
    $obj:    { IstRuleAutomaton, IntegralShadowTree, IstBuilder, IstPlanner, IstEmitter, IstAsyncService, IntegPlanGuard },
    $stmac:  { ist_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (Simpson with 2e4..4e5 panels, power series for `erfi`, central differences with `h = 1e-5`); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — a class with a `$param` field: definite, improper, special-function and parametric requests

```vetra
$cls: "GaussKernel" {
    $field: $param[float64] a;                                              # width parameter; the range annotation a > 0 is assumed by the guard below

    $mtd:"mass"($self_ref) -> f64 { $ret integrate(exp(-self.a * x**2), x, 0.0, $inf); }          # improper, Gaussian leaf
    $mtd:"flux"($self_ref, f64 t) -> f64 { $ret integrate(x * exp(x**2), x, 0.0, t); }             # u-substitution
    $mtd:"tail"($self_ref, f64 t) -> f64 { $ret integrate(exp(x**2), x, 0.0, t); }                 # special function
}
```

| id | request / flat line | class | technique / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `pow/2 V C2` -> `Q`; `mul/2 W Q`; `neg/1 ...`; `call:exp/1 ...` | `Kgauss` | catalog row `integral(0..inf) e**(-a*x**2) (a > 0) -> sqrt(pi/a)/2` (leaf 1499, P07.C02) | `PhfExact` | `Tabulated` |
| 2 | request `mass`: bounds `0..inf`, `ImproperInf` | — | region: guard `a > 0` from the leaf; `ConvKind::Absolute` (p-test dominated by Gaussian) | — | — |
| 3 | `pow/2 V C2` -> `Fsq` (`G`); `call:exp/1 Fsq` -> `Fexpg`; `mul/2 V Fexpg` | u-sub fusion | `x * e**(x**2) -> (1/2) e**(x**2) + C`, cofactor `1/2` | `RegexFusion` | `Differentiated` |
| 4 | request `flux`: `Definite` | — | `F(t) - F(0) = (e**(t**2) - 1)/2`; region all reals | `Structural` | `Differentiated` |
| 5 | `call:exp/1 Fsq` | `Kerfi` | catalog row `e**(x**2) -> (sqrt(pi)/2) erfi(x) + C` | `PhfExact` | `Differentiated` (derivative of `erfi` is `2/sqrt(pi) e**(x**2)`) |

Plan: `mass` evaluates `sqrt(pi/a)/2`; with `a = 2`: **0.626657** (Simpson of `e**(-2x**2)` on `[0, 10]`: 0.626657). `flux(1) = (e - 1)/2 =` **0.859141** (Simpson 0.859141). `tail(1) = (sqrt(pi)/2) erfi(1) =` **1.462652** (series for `erfi(1) = 1.650426`; Simpson 1.462652). `a` is a `Parameter` node, so the class summary marks `mass` as symbolic in `a`: the derivative GST asks the **Leibniz plan** (10.1): `d mass/da = -integral(0..inf) x**2 e**(-a x**2) dx = -sqrt(pi)/(4 a**(3/2))`, which at `a = 2` is **-0.156664** (numeric differentiation of the integral: -0.156664). The guard `a > 0` becomes `INTEG_REGION_GUARD` unless the `$param` range annotation proves it (strict mode would raise `E16004` at plan time if neither is available).

## 17.2 Example B — fused/composite recognition (logarithmic derivative) with domain analysis

`integrate((2*x + 3) / (x**2 + 3*x + 5), x, 0, 2)`

| id | flat line | class | note |
| :-: | :--- | :--- | :--- |
| 1 | `mul/2 C2 V` -> `L`; `add/2 L C3` -> `L` (numerator `2x+3`) | `L` | affine |
| 2 | `pow/2 V C2` -> `Q`; `mul/2 C3 V` -> `L`; `add/2 Q L` -> `Q`; `add/2 Q C5` -> `Q` (denominator) | `Q` | quadratic, discriminant `3**2 - 4*5 = -11 < 0` -> no real roots |
| 3 | `div/2 L Q` | `Fdq` | fusion candidate: log-derivative |
| 4 | verify: derivative GST gives `d/dx (x**2+3x+5) = 2x+3`, hash-cons **equal** to the numerator | `K(f'/f)` | `Logarithmic Rule`: `ln|f| + C` |

Region stage: the discriminant test makes `Q > 0` on all of `R`, so the `abs` is dropped: result `ln(x**2 + 3x + 5)`, valid on `(-inf, inf)`, constant policy `NoneDefinite` for the definite request. Value `ln(15) - ln(5) = ln 3 =` **1.098612** (Simpson: 1.098612). Stamp `Differentiated`: `d/dx ln(q) = q'/q` equals the canonical integrand (numeric check of the derivative, max error 2e-11 on `{-5, -1.5, 0, 2, 7}`). Cost: one derivative hand-off, one discriminant check, no PF call (the log-derivative fusion pre-empts rung 9). A variant with `(x + 1)/(x**2 + 3x + 5)` fails the equality test (ratio of numerator to `q'` is not constant) and **falls through** to rung 9: partial fractions via `PfRequest` (completing the square gives `atan`).

## 17.3 Example C — equality marker and the failing-marker case

`integrate(sin(x) * sin(x), x, 0, pi/2)` produces the lines `call:sin/1 V` -> `Fsin`, `mul/2 Fsin =`. The pattern `^mul/2 F[a-z]+ =$` (no back-reference) selects the **`sin(x)**2` leaf** instead of a generic product rule; verify confirms hash-cons equality of the two operands. Result `x/2 - sin(2x)/4 + C`, region `R`, stamp `Differentiated` (derivative error 3e-11), definite value `pi/4 =` **0.785398**. Likewise `x * x` gives `mul/2 V =` -> `x**2 -> x**3/3 + C`.

**Failing marker.** `integrate(sin(x) * sin(2*x), x, 0, pi/2)` gives `mul/2 Fsin Fsin2`; the marker is **false**, the squared-sine leaf is not a candidate, no table key matches, and the ladder proceeds: after the simplifier's double-angle expansion `sin 2x = 2 sin x cos x` the integrand is `2 sin**2(x) cos(x)`, and rung 3 finds `g = sin x` with `g' = cos x` (abstracting `g` by `u` leaves `2 u**2`, no `x`): `F = (2/3) sin**3(x)`, value **0.666667** (Simpson 0.666667). The trail records `[Table: pass, Linearity: pass, Substitution: applied]`, stamp `Differentiated`.

## 17.4 Example D — `$eval` text through the regex lexer, including a conditionally convergent result

```vetra
$async $fn:"repl_integral"(&IstAsyncService svc, u64 tc) -> Result[IntegPlan, IstError] {
    $var: $handle[Result[IntegPlan, IstError]] h <- svc.eval_plan("integral(0..1) x*e**x dx", IstWish::Both, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> plan -> verify, cached by canonical token hash
}
```

Tokens: `integral IDENT`, `( OP`, `0 NUMBER`, `.. OP`, `1 NUMBER`, `) OP`, `x IDENT`, `* OP`, `e IDENT`, `** OP`, `x IDENT`, `dx IDENT`. The Pratt parser yields a `Definite` request on `mul(x, pow(e, x))`; canonicalization maps `e**x -> exp(x)`; `mul/2 V Kexp` hits the table leaf `x * e**x -> (x - 1) * e**x + C` (key from the catalog row). `C` is stripped (`NoneDefinite`), `F(1) - F(0) = (1 - 1) e - (0 - 1) =` **1.000000** (Simpson 1.000000); stamp `Differentiated`; the parts rung (7.4) would have given the same form, and its tabular result for `x**2 e**x` is `e**x (x**2 - 2x + 2)` (verified by differentiation, error 2e-9).

Second text: `"integral(0..inf) sin(x)/x dx"` hits the Dirichlet leaf (`ConvKind::Conditional`, value `pi/2 = 1.570796`). Absolute convergence fails (`integral |sin x|/x` diverges), so no linearity split or reordering is attempted. The **rigorous tail bound** `|integral(X..inf) sin t/t dt| <= 2/X` (integration by parts once) is the stamp: at `X = 50` the computed `Si(50) = 1.551617` and `pi/2 - Si(50) = 0.019179 <= 2/50 = 0.04`, so the stamp is `Quadrature` with `err_is_rigorous = 1`. (`Si(X) ~ pi/2 - cos(X)(1/X - 2/X**3) - sin(X)/X**2` reproduces `1.551617` at `X = 50`.)

## 17.5 Example E — definite-integral rules: Frullani and Feynman parameter differentiation

`integrate((exp(-x) - exp(-3*x)) / x, x, 0, $inf)`: flat lines `call:exp/1 L` twice (`Fe1`, `Fe2`), `sub/2 Fe1 Fe2`, `div/2 Fdiff V`: **Frullani family**. The limits hand-off (10.3) returns `F(0) = 1`, `F(inf) = 0` for `F(t) = e**(-t)`, both finite; result `(F(0) - F(inf)) ln(b/a) = ln 3 =` **1.098612** (Simpson on `[0, 60]`: 1.098612). Convergence `Absolute`. Stamp `Quadrature`.

`integrate(sin(x)/x * exp(-a*x), x, 0, $inf)` at the parametric request `I(a)`, `a = 1`: no table leaf. The Feynman rung chooses the damping parameter, asks the derivative GST for `d f/da = -sin(x) e**(-a x)`, plans `I'(a) = -integral(0..inf) sin(x) e**(-a x) dx = -1/(1 + a**2)` (a Laplace-kernel integral: the transform engine returns `1/(1 + a**2)` with strip `Re a > 0`, 10.5), integrates in `a` and fixes the constant by `I(inf) = 0`: `I(a) = atan(1/a)`. `I(1) = pi/4 =` **0.785398** (Simpson: 0.785398), `I'(1) = -0.5` (central difference of the numeric integral: -0.500000). Region `a > 0`, stamp `Quadrature` (and `Differentiated` for `I'`).

## 17.6 Example F — no closed form: series hand-off and the numeric fallback with an error target

`integrate(x**x, x, 0, 1)`. Catalog row `x**x -> no elementary closed form; series sum_(n=0..inf) integral(x**n * ln(x)**n / n! dx)`: status `NonElementaryProven` (rung 11 table row R6), wish `Value`. Ladder: rung 10 has no special function; rung 15 hands the integrand to the series engine, which returns the termwise value `sum_(n>=1) (-1)**(n+1) n**(-n)` with the alternating tail bound `|R_N| <= (N+1)**(-(N+1))`: `0.783430510712` after 30 terms, rigorous. Independent check by the functional-approximation hand-off (`QuadRequest`: finite interval, regularity `smooth` with a mild `x ln x` endpoint, `tol_rel = 1e-10`): tanh-sinh gives `0.783430510714`. A **single 5-point Gauss-Legendre panel** gives `0.783110` and two panels `0.783353`; their difference `2.4e-4` exceeds `tol_rel`, so this level is **not accepted** (the numeric ladder refines or moves to N3/N4). The result carries stamp `Quadrature`, `err_bound = 2e-12` (series tail), `err_is_rigorous = 1`.

## 17.7 Example G — contour hand-off to the residue engine

`integrate(cos(x)/(1 + x**2), x, -$inf, $inf)`: class `R` times `cos`, so Fourier-type; rung 14 rewrites `cos x = Re e**(i x)`, closes in the upper half-plane (Jordan: `e**(i k z) R(z)` with `k = 1 > 0` and `R -> 0`; also `deg Q - deg P = 2`, so the arc vanishes; both proofs recorded). `ResidueRequest{f = e**(i z)/(1+z**2), contour = upper semicircle}` returns one pole at `z = i`, order 1, residue `e**(-1)/(2 i)`. Result `2 pi i * e**(-1)/(2 i) = pi/e =` **1.155727** (numeric on `[-2000, 2000]`: 1.155728). Region all reals, `Absolute` convergence. Stamp `Quadrature`. The same integrand with `sin` would be odd -> `0` by the symmetry rule, **before** any contour is built.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16007` (region cap) |
| Stage B match | `O(region)` PHF probes + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16001`, `IstMatchError` |
| Stage C region | `O(region)` interval arithmetic + `O(s)` solve calls (`s` = singular candidates) | region arrays | per request | `E16002` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)` | memo DAG | tasks per request, speculative races | `E16001`, `E16007`, `E16008` |
| Stage E verify | `O(n_points)` derivative evaluations or one hash-cons comparison | stamp record | per result | `E16003` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16006` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `integrate` | Maxima | Rule-based (Rubi-style) | QUADPACK / mpmath | **Vetra IST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Elementary antiderivative | heuristics, Meijer-G, partial Risch | Risch (partial) + heuristics | pattern rules in fixed precedence | none | **ladder + frozen catalog + decided classes R1-R6 (7.10)** |
| Non-elementary decision | partial | partial | by rule coverage | none | **three-valued `ElemStatus`; `Undecided` never reported as non-elementary** |
| Domain / constants | often implicit | implicit | implicit | n/a | **explicit `IstRegion`, `ConstPolicy`, per-component constants** |
| Verification | optional (user differentiates) | optional | tested offline | error estimates | **mandatory stamp before publish** |
| Numeric fallback | separate call | separate call | none | adaptive GK, DE, extrapolation | **ladder N0-N7 with an error target and independent check** |
| Compile-time planning / caching | none | none | none | none | **phase 5.6, query-cached, EBR plans** |
| Peer engines (residue, PF, series, limits, transforms) | partly internal | partly internal | none | none | **typed async hand-offs (10)** |

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion (the node still reaches rungs 1-2 by hash).
2. **Non-regular constraints** (equal operands, constant cofactor, exponent integrality, discriminant sign) are checked in *verify*, not encoded as back-references.
3. **Linearity split of an improper integral** requires each part to converge; otherwise the combined integrand is kept (7.2).
4. **`F(b) - F(a)` across a singularity is never evaluated**: the interval is split and the singular point is treated as an improper endpoint (8.2).
5. **A divergent integral is an error or an explicit infinity**, never a large finite number.
6. **Conditional convergence is a labeled outcome**; PV and Abel summation are separate request kinds.
7. **Cyclic parts** (`I = A + c I`) with `c == 1` proves nothing and returns `Pass`.
8. **Constants**: `C1 + C2` merge only inside one component of the region; `ln|x|` carries one constant per sign of `x`.
9. **`Undecided` is not `NonElementaryProven`**; only the cited R3/R4/R6 proofs earn the negative stamp `ProvenNone`.
10. **Numeric results** are flagged `Numeric`, carry the seed, and are never published as exact; production profiles may forbid them (`allow_numeric_fallback = 0`).
11. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
12. **Catalog entries marked `Distribution` / PV / finite part** keep that status; no ordinary numeric integral is invented for them.
13. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.
14. **Removable singularities** in the integrand are holes of measure zero; a definite integral across one is allowed (9.3); across a non-removable pole it is not.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Differentiation round trip** | for every `table`/`special` catalog leaf with concrete constants, `d/dx(result) == integrand` on random points in the guard region (f64, `1e-9`); failures block the Integral Tree build |
| **Catalog coverage** | every flat-matchable leaf (2006) and structural rule (65) has a generated test expression that resolves to that leaf; every `named` leaf (318) resolves by registry name; every `descr` leaf (301) is reachable through the binding table or an explicit `@integ_rule` test |
| **Definite benchmarks** | each `definite` leaf with a numeric value (Gaussian, Wallis, Beta/Gamma, Frullani, Dirichlet, Euler log-trig, zeta-type) agrees with an independent adaptive quadrature to its stated precision |
| **Fusion soundness** | each fusion family: fused result == unfused (parts / substitution / PF) result up to a constant, including guard edge cases (`n = -1`, `a = 0`, `b**2 = 4ac`) |
| **Termination** | adversarial integrands (deep products, nested parts, cyclic forms) stop within `ladder_budget`; `c == 1` cyclic chains return `Pass` |
| **Risch boundary** | R1-R6 classes: elementary results verified; proved non-elementary cases (`e**(-x**2)`, `1/ln x`, `e**x/x`, `sin x/x`, `sqrt(1 - x**3)`) never return an elementary form; out-of-class cases (genus > 0 outside the catalog) return `Undecided` |
| **Domain and constants** | `1/x`, `tan`, rational with real poles: disconnected region, per-component constants; definite across a pole raises `E16002` or splits |
| **Improper / convergence** | `p`-tests, logarithmic `p`-test, limit comparison, Dirichlet/Abel; `PV integral(-1..1) dx/x = 0` while the ordinary integral raises `E16002` |
| **Multiple integrals** | Fubini unproved -> no reordering; polar/spherical/elliptic Jacobians reproduce area/volume (`pi a b`, `4 pi r**3/3`); order selection reduces ladder cost |
| **Leibniz** | `LeibnizPlan` derivative equals central finite difference of the numeric integral; variable-limit boundary terms; refused when `certificate = 3` |
| **Hand-offs** | each peer request/reply round trip is deterministic; a missed deadline skips an optional rung and raises `E16008` for a mandatory one; a peer SHA change invalidates exactly the dependent plans |
| **Numeric ladder** | N2-N7 meet the error target on smooth, endpoint-singular, oscillatory, PV and multidimensional benchmarks; the reported `err_bound` bounds the true error on the test set (rigorous flag only when proved) |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly |
| **Async ordering** | results independent of task completion order; speculative rung races resolve by the fixed rule of 12.6 |
| **Incrementality** | editing one function invalidates only its IST/summary/plan/code (and callers on signature change); a rule patch invalidates only dependents |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Backprop engine (potential/energy recovery consumer): [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)
- Rule catalog and container: [`integrals.md`](./integrals.md), [`integral-tree-container.md`](./integral-tree-container.md)
- Model document and derivative companions: [`gradient-shadow-tree-engine.md`](../grad/gradient-shadow-tree-engine.md), [`gradient-tree-container.md`](../grad/gradient-tree-container.md), [`derivatives-regex.md`](../grad/derivatives-regex.md), [`derivatives-id-map.md`](../grad/derivatives-id-map.md)
- Peer catalogs and containers: [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md), [`limits.md`](../limits/limits.md), [`series.md`](../../math/series/series.md), [`residues.md`](../residues/residues.md), [`functional-approx.md`](../../math/functional-approx/functional-approx.md), [`fourier-transforms.md`](../../transforms/fourier/fourier-transforms.md), [`laplace-transforms.md`](../../transforms/laplacian/laplace-transforms.md), [`mellin-transforms.md`](../../transforms/mellin-transform/mellin-transforms.md), [`hankel-transforms.md`](../../transforms/hankel-transform/hankel-transforms.md)
- Peer shadow-tree engines: see the table of section 10 (file names PENDING CONVENTION until written)

## 18.6 Open items

1. **Request spelling** (`integrate`, `$integrate`, `integral(...)`) and the attribute spellings `@integ_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16001..E16008` and the **opcode range** `0x80..0x8F` have no registry entry.
3. **Permanent id map** (`integrals-id-map.md`, `integrals-regex*.csv`) is specified (6.8) but not generated.
4. **Class heuristic**: the `table/special/definite/descr` split of 5.4 is textual; the `descr` count (301) will move when the generator learns more catalog idioms.
5. **Algebraic Risch** (Trager/Davenport, genus > 0): outside the decided boundary (7.10); whether to add it is a scope decision.
6. **`tower_max`, budgets and spot-check parameters** are design targets to be tuned by the benchmark plan.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `integrals.md`, SHA-256 `ed698502b48de3ca8410afe3408e33e9d1591a57b9c11b4e7fc7114dc7d7a4a9` (identical to the container's coverage proof) |
| Catalog leaves | 2690 (2625 rows + 65 rules), 62 chapters in 7 parts |
| Heuristic classes (section 5.4) | rule 65, table 774, special 123, named 318, nonelem 18, definite 1091, descr 301 (sum 2690) |
| Flat-matchable leaves (`table + special + nonelem + definite`) | 2006 |
| `RegexSet` capacity check | 2006 flat-matchable leaves vs `max_set_patterns` 4096 -> 1 shard; 318 `named` leaves use `name-*` patterns only |
| Permanent-id plan | 62 blocks `0x00..0x3D` (one per chapter), 194 blocks free (`0x3E..0xFF`) |
| Parser | `regen.parse` helper (read-only import); classification script in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3, no third-party libraries; results quoted in section 17 and 7 |

The `class` split is a **heuristic text classification**, not a semantic proof; it exists to make the automatic-vs-bound split explicit and reproducible. Regenerate this record whenever `integrals.md` changes (its SHA-256 is embedded above).
