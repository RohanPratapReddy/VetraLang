# MELLIN SHADOW TREE (`MST`) — AST-ALIGNED MELLIN / INVERSE-MELLIN TRAVERSAL, STRIP-AWARE REGEX-DRIVEN PAIR MATCHING, MELLIN-BARNES / ASYMPTOTIC-RESIDUE PLANNING AND ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Mellin Shadow Tree (MST)**. It is the Mellin-transform analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST"), a sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST") and of the Fourier Shadow Tree ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md), "FST"), whose section numbering (1-19) and conventions are kept. The MST is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`MstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a Mellin transform can be requested (the transform of a function on `(0, inf)`, of a harmonic or Dirichlet sum, of a probability density as a moment function, of a Euler-type ODE/PDE; the inverse Bromwich transform; Mellin-Barnes evaluation of Meijer G / Fox H functions; asymptotic expansion of an integral by the poles of its Mellin transform; the log-grid numerical transform), **matches** each expression against the **single frozen Mellin catalog tree** ([`mellin-tree-container.md`](./mellin-tree-container.md), 371 leaves of [`mellin-transforms.md`](./mellin-transforms.md)) in **both directions** (forward key = the function side, reverse key = the Mellin-symbol side **plus its strip**), using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a technique ladder (table pair, linearity, strip algebra, power/scaling/argument-power rules, Euler operators, Hardy-type integration, Mellin convolution, harmonic sums, special-function parameter unification, analytic continuation, Mellin-Barnes contour closing, residue asymptotics, sibling-transform and numeric hand-offs) and produces **transform plans** whose every result carries a **convention**, a **result type**, a **fundamental strip** (with its analytic-continuation status and pole bookkeeping), a **space**, an **exactness class** and a **verification stamp** (round trip, Parseval/Plancherel, pairing, quadrature).
- **NOTE**: The engine instantiates the **Transform-Engine Core (TEC)** that the Fourier engine specifies once (sections marked `[TEC]` in [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md): 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0). **This document references the core by section number instead of restating it** ("TEC 7.3" = section 7.3 of the Fourier engine) and gives only the **Mellin instantiation row** (3.3 below): its convention registry (7.2 here), its property wrappers and **strip arithmetic** (7.3, 7.7, 8.1), its inversion ladder (7.10), its discrete / numeric algorithms (7.11-7.13) and its adjoint rule (10.1). The **Mellin-specific layer** is: fundamental-strip propagation with analytic continuation and pole bookkeeping (7.7, 7.8), special-function parameter unification (7.5), Mellin-Barnes contours (7.9), asymptotics by residues (7.10), the exponential change of variable to Laplace / Fourier (10.6), products of random variables (7.14) and the log-grid method (7.12).
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between cooperating engines, section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing the catalog and the container (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (Simpson quadrature in the logarithmic variable, a Lanczos complex Gamma function, direct Bromwich line integrals, trapezoid log-grid sums); **nothing in this specification was compiled or run** beyond those checks.
- **NOTE**: The route columns of 5.4 (`TBL`, `SPF`, `OPR`, ...) are a **chapter/group-level classification** of catalog entries (with *computed* counts), not a semantic proof (same status as the `class` column of the GST and the routes of the FST). Soundness never rests on them: every closed form is stamped (8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 521 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `3df06f011fcc...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::advmath`, `$std::math`, `$std::stats`. Somewhere a **Mellin transform** is requested: `mellin(f, x, s)` of a symbolic function on `(0, inf)`, `imellin(F, s, x)` of a symbolic Mellin symbol, the moment function `E[X**(s-1)]` of a density, the Mellin symbol of a Cauchy-Euler operator, the Dirichlet-series symbol of a harmonic sum `sum a_n f(n*x)`, a Meijer G or Fox H function evaluated through its Mellin-Barnes integral, or the **small/large-argument asymptotics of an integral** read off the poles of its Mellin transform. Evaluating that dynamically costs search time at run time, and, worse, it **silently drops the one piece of data that makes a Mellin result a function rather than a formula: the fundamental strip**. The catalog proves the point: `Gamma(s)*zeta(s)` is the Mellin transform of `1/(e**x - 1)` on `Re(s) > 1` **and** of `1/(e**x - 1) - 1/x + 1/2` on `-1 < Re(s) < 0`; `pi/(s*sin(pi*s))` is `ln(1 + x)` on `-1 < Re(s) < 0` and `ln(1 + 1/x)` on `0 < Re(s) < 1`; `K**(s+1)/(s*(s+1))` is the put payoff for `Re(s) > 0` and the call payoff for `Re(s) < -1` (*computed*: 10 groups of rows, 12 extra rows, share a Mellin-symbol text and differ only in the strip, 6.9). A **compile-time shadow tree** does the matching, strip arithmetic, convention alignment and algorithm selection *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a closed-form symbol with its strip, a meromorphic continuation with its pole table, an asymptotic expansion with its order, or a numerical log-grid program.

The defining differences from the Fourier, integral and derivative engines:
1. **The strip is the region, and it moves.** A Fourier region is a frequency set with an analyticity half-width; a Mellin region is a **vertical strip `alpha < Re(s) < beta`** (possibly a half-plane, the whole plane, or empty) that **shifts** under power multiplication, **scales** under argument powers `f(x**p)`, **reflects** under `x -> 1/x`, **intersects** under sums and Mellin convolutions and **adds (Minkowski)** under products. The TEC rule "intersection of strips = `min` of `strip_sigma`" (TEC 8.1) is **not valid** here (strips are not centred, 3.3), so the MST tracks `(alpha, beta)` itself (7.7).
2. **The same symbol has several inverses.** Which function a Mellin symbol inverts to depends on the line `Re(s) = c` chosen between its poles. Analytic continuation across a pole **changes the function** (`Gamma(s)` inverts to `e**(-x)` on `c = 1/2`, to `e**(-x) - 1` on `c = -1/2` and to `e**(-x) - 1 + x` on `c = -3/2`, checked in 17.7). Results are therefore typed **strip-valid** or **continued**, with the poles crossed recorded (7.8).
3. **Asymptotics are a first-class request.** The poles of `M{f}(s)` to the left (right) of the strip *are* the expansion of `f` at `0+` (`+inf`): residues give coefficients, pole orders give `(ln x)**m` factors (catalog leaves 29, 76, 339-344). Order tracking and remainder control hand off to the series and limits engines (7.10).
4. **Special functions live in Gamma quotients.** Bessel, hypergeometric, Meijer G and Fox H functions are the *inverse Mellin transforms of Gamma-quotient symbols*; recognition is parameter unification onto one normal form (7.5), and evaluation is a Mellin-Barnes contour with **pole families to be separated** (7.9), a job shared with the residue engine.
5. **One catalog, two directions.** Unlike Fourier/Laplace there is no separate inverse catalog: the 371 leaves hold both directions (rows are pairs, inverse statements are rules and worked rows). The tree has **one root subtree** with a forward key and a **reverse key that includes the strip** (6.9); consistency checks are still forward/inverse round trips (8.4).
6. **The discrete analogue is the logarithmic grid, not an FFT of samples.** A Mellin transform on a line is a Fourier transform in `u = ln x` of `f(e**u)*e**(c*u)` (leaves 45-46, 218-221): the numerical route is a *geometric* sampling plus an FFT ("FFTLog"-type), with its own aliasing/truncation conditions (7.12), plus Dirichlet series for arithmetic data (7.11).

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong symbol or a wrong function** | every closed form is stamped by round trip, Plancherel/Parseval, pairing or interior-point quadrature before publish; **strip, continuation status, convention, type and exactness travel with it** (7.2, 7.7, 7.8, 8.4) |
| 2 | **Strip-correct** | one strip algebra (7.7, 8.1) with exact rules for each wrapper; a result is never evaluated outside its strip unless typed `Continued` (7.8, `E16095`) |
| 3 | **Fast** | exact `O(1)` perfect-hash lookup (forward and reverse keys) first; regex only for fusion/family/text patterns; cost-ordered ladder; log-grid plans cached by `(N, h, c, kind)` (6, 7, 9) |
| 4 | **Honest about continuation and asymptotics** | `Continued` results carry the pole table; asymptotic expansions carry the order, the remainder exponent and the converse-mapping conditions (7.8, 7.10) |
| 5 | **Low compute** | hash-consed CSE of signals, memoized transform DAG, one Gamma-quotient evaluator shared by all special-function rows, FFTLog amortisation over many `x` (9) |
| 6 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 7 | **Exhaustive** | every transform-requesting construct class in 5.1 is handled; every one of the 13 chapters (24 groups, 371 leaves) is bound in 5.4 |
| 8 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16091..E16098`; budgets on every search loop (7.1 termination guard) |
| 9 | **Deterministic** | node numbering from AST ids, sorted pole tables, deterministic PRNG seeds for sample points, no completion-order dependence, bit-reproducible log-grid plans (12.6) |

## 1.3 Where the MST sits

New compile phase **5.15 "Mellin Shadow"** (**PENDING CONVENTION**: phase number from the cross-engine allocation) after *borrow / lifetime checking* (phase 5) and before *decorator expansion + monomorphization* (phase 6); it runs on the **typed, checked AST** and again after monomorphization for generic functions. It **needs the derivative GST** (parameter derivatives, `f'` for derivative rules, `F^(n)(s)` for logarithm multiplication) and the peers of section 10, and is *needed by* the GST in one direction: the **adjoint rules** of 10.1 and by the IST for transform-kernel integrals (`TransformRequest` kind 4, 10.2).

| # | Phase (compilation-engine section 1.4) | MST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types, constants, `$const` values, parameter ranges (needed to prove `a > 0`, `Re(s)` guards) |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields or buffers read by a transform) |
| 5.5 | Gradient Shadow (GST) | peer: derivative and adjoint plans (`0x70..0x7F`) |
| 5.6 | Integral Shadow (IST) | peer: defining integrals (`0x80..0x8F`) |
| 5.7 / 5.8 / 5.9 / 5.10 / 5.11 | Limits / Series / Residues / Partial-fractions / Sequences shadows | peers (10.3-10.5): `0x90..0x9F`, `0xA0..0xAF`, `0xB0..0xBF`, `0xC0..0xCF`, `0xD0..0xDF` |
| 5.12 / 5.13 / 5.14 | Fourier / Laplace / Z shadows | sibling transforms on the shared TEC (10.6): `0xE0..0xEF`, `0xF0..0xFF`, `0x0100..0x010F` |
| **5.15** | **Mellin Shadow (this spec)** | **build MST, match pairs, align conventions, propagate strips, plan continuation / Mellin-Barnes / asymptotics, verify** (opcode block `0x0110..0x011F`) |
| 5.16 | Hankel shadow | sibling transform (`0x0120..0x012F`) |
| 5.17 | Functional-approximation tree | peer: numeric methods, contour quadrature, grid design (`0x0130..0x013F`) |
| 6 | Decorator/macro expansion, monomorphization | re-key MST per instantiation |
| 7 | VIR construction | consumes the plan: emits `mt.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted closed forms and log-grid kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `MT_*` ops (u16 opcode block `0x0110..0x011F`, 12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    MST["Mellin Shadow Tree<br/>(SoA, same ids)"]
    MT["Mellin tree<br/>(371 leaves, one PHF + reverse index with strip)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Technique ladder<br/>(plan + strip algebra + cost model)"]
    PEERS["Peer engines<br/>deriv GST / IST / residue / PF / limits / series / func-approx / Fourier, Laplace, Z, Hankel"]
    PLAN["MstPlan<br/>(closed form + strip + continuation + stamp, or expansion, or log-grid program)"]
    VIR["VIR mt.* / Tier-1..3 JIT"]

    SRC --> AST --> MST
    MT <--> MST
    RX <--> MST
    MST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "MST" adds on top of existing pieces

| Existing piece | What it already provides | What the MST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel annotation tree (request kind, direction, convention, strip, continuation state) |
| Mellin tree (container) | rule lookup by head/shape, 371 leaves, `MellinEmitter` / `MellinBarnesResidue` (container sections 6-12) | the **traversal that asks the right question for every node**, the convention registry, the strip algebra, the property rewrite engine, special-function unification, continuation bookkeeping, asymptotic and Mellin-Barnes planning, hand-offs, verification |
| Derivative GST | derivative and adjoint plans | `f'`, `F^(n)(s)`, parameter-derivative certificates, **exact adjoint rules** for transform outputs (10.1) |
| Integral Shadow Tree | defining integrals, Bromwich integrals | the MST answers the IST's `TransformRequest` kind 4 ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) with the strip as the convergence region, and calls the IST for the defining integral on a table miss |
| Fourier Shadow Tree (TEC owner) | the transform core | the Mellin instantiation of every TEC contract, and the exponential-change-of-variable conversions to and from the FST/Laplace engines (10.6) |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **function-pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **MST** | Mellin Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *signal-region* node |
| **TEC** | Transform-Engine Core of [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) (types of its 3.1, algorithms of its 7.2-7.7, 8.4, 9.4, 10.0) |
| **Request** | A node asking for a transform: direction (`Forward`/`Inverse`), kind (1-D, n-D, Fourier-Mellin, harmonic sum, asymptotic expansion, Mellin-Barnes evaluation, moment, Perron, log-grid, operator symbol), variable(s), convention, wish (`Symbolic`, `Numeric`, `Both`), tolerance, and for inverse requests the **line `c`** (or a request to choose it) |
| **Signal region** | The sub-DAG below a request: all nodes that depend on the transform variable `x` (or `s` for the inverse). Only region nodes get an `MstNodeHot` record |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `V/C/A/X/E/R/...`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (scaled/powered/logarithm-weighted catalog function, harmonic sum, Mellin convolution, Gamma-quotient special function) as one catalog leaf or one property chain |
| **Convention** | The registry entry of 7.2 (kernel offset, orientation, normalisation): catalog label `A` is the catalog's `x**(s-1)` kernel |
| **Strip** | The open vertical set `alpha < Re(s) < beta` of absolute convergence (`MelStrip`, 3.2); half-planes use infinite ends; a degenerate **line** `Re(s) = c` marks a regularised (Abel / distributional) transform |
| **Strip-valid / Continued** | A result is *strip-valid* when it equals the defining integral on its strip; *continued* when it is the meromorphic continuation across poles (7.8) and carries the crossed poles |
| **Pole table** | Sorted list of `(location, order, principal part)` of a meromorphic symbol that the planner has located (exact, from the table, or from the Gamma-quotient normal form) |
| **Symbol normal form** | `c * rho**(-s) * Prod Gamma(b_j + B_j*s) Prod Gamma(1 - a_j - A_j*s) / (Prod Gamma(1 - b_j - B_j*s) Prod Gamma(a_j + A_j*s))` (Fox H symbol; Meijer G when all `A_j = B_j = 1`), 7.5 |
| **Pole family** | The poles of one Gamma factor (left family `s = -b_j/B_j - k/B_j`, right family `s = (1 - a_j + k)/A_j`); a Mellin-Barnes contour **separates** the two families (7.9) |
| **Technique ladder** | Fixed cost-ordered list of techniques (7.1); each rung returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`MstPlan`)** | Execution-ready description: closed-form program, expansion program or log-grid program, convention, type, strip, continuation, exactness, stamp |
| **Stamp (`TecStamp`)** | Verification evidence (TEC 8.4): `Tabulated`, `RoundTrip`, `Parseval`, `Pairing`, `Quadrature`, `Symmetry`, `ProvenNone`, `Unverified`; for Mellin the sample points lie **inside the open strip** (8.4) |
| **Exactness (`MstExact`)** | `Symbolic`, `ExactConst` (closed form in `pi`, `zeta` values, rational arguments of Gamma), `Float` with a stated error bound |
| **Summary (`FunctionMstSummary`)** | Interprocedural abstraction of a function used as a signal or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `MST` annotation arrays, (2) `FunctionMstSummary`, (3) one `MstPlan` per request, (4) emitted code (VIR / bytecode / log-grid kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: MstDir : u8 { Forward = 0, Inverse = 1 }

$enum: MstReqKind : u8 {
    None = 0, Cont1D = 1,                                          # M{f}(s), Bromwich inverse
    ContND = 2,                                                    # multidimensional: tube domain in C**n (leaf 53)
    FourierMellin = 3,                                             # polar: Mellin in r, Fourier series in theta (leaves 52, 223-225)
    Harmonic = 4,                                                  # sum_k lam_k f(mu_k x), Lambert / Dirichlet-series forms
    Asymptotic = 5,                                                # expansion of f at 0+ or +inf from the poles of M{f}
    Barnes = 6,                                                    # Meijer G / Fox H / pFq via Mellin-Barnes contour
    Moment = 7,                                                    # E[X**(s-1)], products / ratios / powers of random variables
    LogGrid = 8,                                                   # numerical transform on the geometric grid (7.12)
    Perron = 9,                                                    # summatory functions: Perron / Tauberian forms (leaves 230-235)
    Operator = 10,                                                 # Mellin-multiplier operators: Hardy, Stieltjes, Erdelyi-Kober, Riemann-Liouville
    Euler = 11,                                                    # Cauchy-Euler ODE, wedge/crack PDE, Black-Scholes in Mellin space
    Property = 12                                                  # stand-alone theorem request (Plancherel, Parseval, Ramanujan master theorem)
}

$enum: MstNodeKind : u8 {
    Constant   = 0,   # no dependence on the transform variable: factors out (linearity)
    Signal     = 1,   # depends on x (or on s for an inverse request)
    Parameter  = 2,   # depends on a $param field / requested parameter, not on the variable
    PiecewiseF = 3,   # truncated / tail powers, H(1-x), H(x-1), indicator of [a,b], ternary, floor: recognised as T/W-class or split at breakpoints
    Discrete   = 4,   # integer-indexed sum over n (harmonic sums, Lambert series) or an arithmetic coefficient sequence
    Distribution = 5, # delta(x - a), delta^(k), compactly supported distributions on (0, inf)
    Homogeneous = 6,  # pure power x**a (empty strip, regularised line transform)
    Opaque     = 7    # foreign / unknown callee without summary: needs @mt_rule or numeric fallback
}

$enum: MstMatchSource : u8 {
    None = 0, PhfExact = 1, PhfReverse = 2, RegexFusion = 3, RegexText = 4, NamedClass = 5, Structural = 6, UserRule = 7,
    Handoff = 8,          # result came from a peer engine (residue, series, limits, sibling transform, integral)
    Numeric = 9           # contour quadrature / log-grid program, flagged
}

$enum: MstTechnique : u8 {                       # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, Power = 2, Scaling = 3, ArgPower = 4, Euler = 5, Integration = 6, ProductConv = 7,
    Harmonic = 8, Special = 9, Continuation = 10, Barnes = 11, Residue = 12, Asymptotic = 13, Distribution = 14,
    Sibling = 15, Integral = 16, Numeric = 17, None = 255
}

$enum: MstExact : u8 { Symbolic = 0, ExactConst = 1, Float = 2 }
$enum: MstWish : u8 { Symbolic = 0, Numeric = 1, Both = 2 }
$enum: MstStripKind : u8 { Empty = 0, Strip = 1, RightHalf = 2, LeftHalf = 3, Plane = 4, Line = 5 }    # Line: regularised transform on Re(s) = c (Abel / distribution)
$enum: MstContKind : u8 { StripValid = 0, Continued = 1 }
$enum: MstInvMethod : u8 { Table = 0, ResidueLeft = 1, ResidueRight = 2, Rational = 3, Barnes = 4, ContourNumeric = 5, LogGrid = 6, Saddle = 7 }

$enum: MstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, Real = 16, Positive = 32, Monotone = 64, Analytic = 128,
    CompactSupport = 256, OneSided = 512, FromText = 1024, HasLog = 2048, HasSum = 4096, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: MstNodeHot {
    u32 rule;            # tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # MstNodeKind
    u8  match_source;    # MstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # MstFlag bitset
    u8  technique;       # MstTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: MstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 base_node;       # catalog-function node under a property chain (the matched pair)
    u32 chain_head;      # first wrapper of the property chain (7.3)
    u16 guard_note;      # DomainGuard id from the tree, if any
    str note;            # human-readable match/ladder trace (--emit=mt-trace only)
}
```

## 3.1 The TEC types as used by the MST

The MST uses the TEC types **unchanged** ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) 3.1): `TecSpace`, `TecValueType`, `TecStampKind`, `TecConvention`, `TecRegion`, `TecStamp`, `TecResult`, `FstStep` (renamed in this document as `MstStep`, same layout). The Mellin instantiation of their *meaning* is the table of 3.3; the data that do not fit a TEC field travel in the **Mellin extensions** below, attached to each `TecResult` by `result_slot`.

## 3.2 Mellin extensions: strip, continuation, pole table

```vetra
$struct: MelStrip {            # the TEC region of a Mellin result: ONE vertical strip (an interval of Re s), never a union
    f64 lo; f64 hi;            # alpha, beta; -inf / +inf for half-planes and the plane
    u8  open_lo; u8 open_hi;   # 1 = open end (the normal case); 0 only for a closed Line
    u8  kind;                  # MstStripKind
}

$struct: MelPole {             # one entry of the pole table (sorted by Re, then Im)
    f64 re; f64 im;            # location (algebraic poles carry im = 0; lattices use the lattice record below)
    u16 order;                 # pole order (1 = simple)
    u32 principal;             # handle: principal part (coefficients c_-1 .. c_-order, symbolic)
    u8  side;                  # 0 left of the strip (-> expansion at 0+), 1 right of the strip (-> expansion at +inf), 2 on a crossed contour (continuation, 7.8)
    u8  lattice;               # 1: the pole recurs on an arithmetic progression (Gamma(s) at -n; 1/(1 - q**s) at 2*pi*i*m/ln(1/q), log-periodic)
}

$struct: MelRegionExt {        # attached to every TecResult of the MST
    MelStrip strip;            # == the TecRegion.lo/hi (single interval); strip_sigma is DERIVED (hi - lo)/2, +inf for half-planes / the plane
    u8  cont;                  # MstContKind
    u32 poles;                 # handle: sorted $arr[MelPole] (poles crossed if Continued; poles bounding the strip otherwise)
    f64 alpha_x0; f64 beta_xinf;     # growth data of f: f = O(x**(-alpha - eps)) at 0+, O(x**(-beta + eps)) at +inf (limits hand-off)
    f64 vert_decay;            # exponent r with |F(c + it)| = O(|t|**(-r)), or -theta for |F| = O(exp(-theta*|t|)) (sector of analyticity of f, leaves 349-350)
    f64 sector_theta;          # f analytic in |arg x| < theta (0 = real axis only, pi = whole cut plane)
    f64 x_lo; f64 x_hi;        # support hull of f in (0, inf) (compact support => entire F, leaf 366)
    u8  abel;                  # 1: transform defined only in the Abel / regularised sense (sin, cos, leaves 21-22, 118-119)
}

$struct: MelConventionExt {    # carried next to TecConvention (7.2): what (ca, cb) cannot express
    i8  off;                   # kernel exponent offset: 0 standard x**(s-1); +1 moment form x**s (E[X**s]); -1 ...
    u8  reflect;               # 1: kernel x**(-s-1) (transform of f(1/x))
    f64 line_c;                # unitary line for the Plancherel pairing (default 1/2 for L2(dx))
}

$struct: MstPlan {
    u64 plan_hash;                  # content hash of (def, request, wish, tol, convention, line, rules_sha, O-level)
    u8  dir;                        # MstDir
    u8  req_kind;                   # MstReqKind
    u32 n_results;
    $arr[TecResult] results;        # post-order; the last one answers the request
    $arr[MelRegionExt] mel;         # one per result (parallel array)
    $arr[MstLogGrid] grids;         # one per numeric sub-request (7.12)
    u64 cost_estimate;              # model units (9.2, TEC 9.4)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: MstLogGrid {               # attached to LogGrid / ContourNumeric results (7.12)
    u32 n; f64 h; f64 u0; f64 c;    # grid size, log step, left end in u = ln x, bias line Re(s) = c
    u8  kind;                       # 0 forward on the line, 1 inverse on x-grid, 2 Mellin convolution by FFT
    u8  exact; f64 trunc_bound; f64 alias_bound;    # truncation (decay at both ends) and aliasing (log-band-limit) estimates
    u32 twiddle_table;
}

$struct: FunctionMstSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  signal_class;               # if the function is used as a signal: class tag (6.3)
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST, IST and FST: all MST arrays are *parallel arrays over region-dense indices* (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region); `MstNodeHot` is 16 bytes = 4 per cache line; `TecResult` and `MelRegionExt` records are sparse (one per request plus one per reduced sub-request).

## 3.3 Instantiation row: how the Mellin engine fills the TEC slots

The instantiation row of [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) 3.2 reads: kernel `x**(s-1)` on `(0, inf)`; region "vertical strip `a < Re s < b`"; space "strip of absolute convergence"; inversion "line integral in the strip"; adjoint "transposed kernel"; discrete analogue "Dirichlet series". This design **agrees with that row** and refines it in the following ways (each is listed as a mismatch in the author's report and in 18.6):

| TEC slot | Mellin instantiation | Refinement of the core row |
| :--- | :--- | :--- |
| `kernel` | `x**(s-1)`; registry labels A-E (7.2) | `TecConvention (ca, cb)` is reused (`cb = +1` standard, `-1` reflected kernel `x**(-s-1)`, `ca` = unitary normalisation exponent); the kernel **offset** and the **unitary line** do not fit and live in `MelConventionExt` |
| `region` | **one strip `(alpha, beta)`** in `Re(s)`; `TecRegion.lo[0], hi[0]` hold `(alpha, beta)`; excluded points = poles of the symbol (inside the continued region) | TEC 8.1 combines strips by `min(strip_sigma)` (centred half-widths). Mellin strips are **not centred** and **shift/scale/reflect**, so the MST tracks `(alpha, beta)` and *derives* `strip_sigma = (beta - alpha)/2` (`+inf` for half-planes) only for TEC consumers. Combinators: intersection (sum, convolution), Minkowski sum (product), affine image (power, scaling in argument) in 8.1 |
| `space` (`TecSpace`) | `L1` = absolute convergence on the strip (weighted `L1(x**(sigma-1) dx)`); `L2` = Plancherel line `c`; `Regularised` = Abel-summed / zeta-regularised; `Measure` = atoms `delta(x - a)`; `Formal` = continued symbol with no integral claim | `Tempered` is unused; **continuation is not a space but an attribute** (`MelRegionExt.cont`), because a continued symbol is a meromorphic function, not a transform of the original `f` |
| `support_lo/hi` | support hull of `f` in `(0, inf)` | compact support in `(0, inf)` gives an **entire** symbol of exponential type (Paley-Wiener-Schwartz for the multiplicative group, leaf 366); `support in (0, b]` gives a right half-plane; `[a, inf)` a left half-plane |
| `strip_sigma` | derived value only | Fourier analyticity half-width role is played by `MelRegionExt.sector_theta` (f analytic in `|arg x| < theta` iff `|F(c + it)| = O(exp(-theta*|t|))`, leaves 349-350) |
| inversion rule | Bromwich line `Re(s) = c` **chosen inside a stated strip**, evaluated by table, residue sum (left or right closing), Mellin-Barnes / Meijer identification, rational symbols, numeric contour or log-grid (7.10) | the core row names only the line integral; the MST makes the **line a request parameter** (the same symbol has different inverses on different lines, 17.7) |
| adjoint rule | with the Plancherel pairing `<f, h> = integral conj(f) h x**(2c-1) dx` on `(0, inf)` and `<F, G> = integral conj(F) G dt` on the line, `M_c^* = 2*pi * M_c^(-1)` (**the same constant as Fourier convention A**, checked in 17.8); for the bilinear (non-conjugate) pairing the adjoint is the transposed kernel `x**(s-1)` itself | the core row ("transposed kernel") is the bilinear statement; the Hermitian statement needs the weights `x**(2c-1)` and the factor `2*pi` |
| discrete analogue | **log-grid DFT** (numerical, 7.12) and **Dirichlet series** (arithmetic, 7.11) | the core row names Dirichlet series only; the numerical discrete transform is the geometric-grid FFT (leaves 218-221) |
| convention registry | five labels (7.2) with exact strip mapping | the Mellin conversions change the **strip** (`s -> s + off`, `s -> -s`), which Fourier conversions never do |

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; assign `node_kind` relative to each request's variable set; `height`; hash-cons id; canonicalize | per function | MST skeleton, `ExprDag` view |
| B | **Match** | For each signal-region node: forward PHF (or **reverse** PHF with strip for inverse requests) -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Region** | Strip of every matched row and the **strip algebra of the wrappers above it** (8.1), growth exponents `alpha_x0`, `beta_xinf` (limits hand-off), support hull, sign/monotonicity/reality flags, analytic sector, pole table of the symbol | per request (interval arithmetic + peer limit queries) | `TecRegion`, `MelRegionExt`, flags |
| D | **Plan** | Technique ladder with cost model and budgets (7, 9): convention alignment, property chains, special-function unification, continuation, Mellin-Barnes closing, asymptotic expansion, reduced sub-requests, hand-offs | per request (tasks) | `MstPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): round trip through a different inversion route, Plancherel/Parseval, test-function pairing, interior-point quadrature in the log variable | per result | stamped `TecResult`s |
| F | **Emit** | Instantiate rule programs through `MellinEmitter` / `MellinBarnesResidue` (container sections 6-12) and log-grid planners into VIR / bytecode / kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` closed form unless `MstConfig.tec.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

## 4.2 Stage A: iterative post-order traversal

```
visit(root_fn_body):
    stack <- [(root, state=Enter)]
    while stack not empty:
        (n, st) <- pop
        if st == Enter:
            push (n, Exit); push children of n in reverse order as Enter
        else:                                     # Exit: all children classified
            classify(n)                           # node_kind (per active variable set), hash-cons id, height = 1 + max(child heights)
            if is_request(n): open_request(n)     # records direction, var(s), convention, line c, wish, tol; marks its signal sub-DAG as region
```

- **No recursion** (deep generated signals cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`. Equal sub-expressions get one id: the basis for CSE (9.3), the memoized transform DAG (`MstMemoCache`) and the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the container's key32, the FNV-1a of the whitespace-free catalog expression, *checked* against the stored keys: `8e780c6d` for the first pair row `delta(x - x_0) ...` of the container, reproduced by the helper): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `1/y -> y**(-1)` for atoms, `x**a * x**b -> x**(a+b)`, `sec/csc/cot -> reciprocal`, `Heaviside(1 - x) -> H(1 - x)`, `exp(-a*x**p)` kept as an `E`-class head, `ln(1/x) -> -ln(x)`, associative-commutative operands sorted by hash-cons id. Catalog and program text pass through the same canonicalizer, so `exp(-a*x**2)` and `e**(-a*x**2)` are one key.
- **Variable sets and roles**: a request names its transform variable `V = {x}` (positive real; an `n`-tuple `{x1, ..., xn}` for `ContND`) and the Mellin variable `s` (a **fresh bound complex variable**: SSA renames it, so it cannot be captured). The domain `x > 0` is part of the request: a signal whose domain includes `x <= 0` is `E16092` unless it is restricted by `H(x)` or by the declared `x : f64 > 0` type. A node is `Signal` if it depends on `x`; `Parameter` if it depends only on other varying symbols (`a`, `p`, `nu`, a `$param` field); `Constant` otherwise. For an **inverse** request the spectral variable `s` is `V` and the output `x` is fresh.
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `x#k`.

## 4.3 Statements and assignments

| Source form | MST handling |
| :--- | :--- |
| `F <- mellin(f, x, s);`, `F = ...;`, `e -> F;`, chained `a <- b <- e;` | one definition `F#k := request`; the plan result (with strip) is bound to `F#k`; later uses of `F#k` as a symbol are `Constant` w.r.t. `x`, but **keep their strip** as a typed attribute of the value |
| `(Fa, Fb) <-- (mellin(f, x, s), mellin(g, x, s))`, `-->` | arity-checked parallel definitions; independent tasks sharing CSE; a following product `Fa * Fb` is recognised as the Mellin-convolution plan (7.5) |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `S += mellin(...)`, `++ / --` | desugared to `S#k+1 := S#k op request`; strips of the two operands **intersect** (7.7) |
| `+++` cumulative sum | `Discrete` path: a cumulative sum over `n` of `a(n)` is a Dirichlet-series symbol divided by `s` (**Perron**, leaves 231, 263-264) |
| assignment into a place (`A[i] <- mellin(row, x, s)`) | request hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time when its inputs are constants (for instance a Mellin *value* `Gamma(4)*zeta(4) = pi**4/15` with `ExactConst`); the value is folded |

## 4.4 Control flow

| Construct | MST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside a signal** on `x` | `PiecewiseF`: pieces are matched against the truncation class `H` and the window class `W` first (`H(1 - x)`, `H(x - 1)`, indicator of `[a, b]`, `x**c` for `x < 1` and `x**(-d)` for `x > 1`); otherwise the planner splits at the predicate boundary (solve-engine hand-off), transforms each piece with its own sub-request and sums by linearity (strips of the pieces **intersect**; truncated pieces on `(0, b]` and `[a, inf)` give complementary half-planes whose intersection may be a proper strip, catalog row 92) |
| `$if` **around** a request | planned once per branch; both plans cached; the runtime picks one |
| `$switch` / `$match` on the signal | arm-wise split as for `$if`; arms with unreachable guards are dropped |
| `$loop`, `$for`, `$while`, for-each containing a request | **loop-invariant signal**: the request is hoisted and planned once; **loop-variant** signal with the loop variable as a parameter: planned once as a *parametric* request `F(s; p)`, closed form in `p` if one exists (`mellin(exp(-k*x**2), x, s)` per `k`, a power law in `k`), else a **batched** transform; loop-carried signal: per-iteration plan only. A `$for` that evaluates `sum_k lam_k * f(mu_k * x)` is **fused to a `Harmonic` request** (6.4) |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan |
| `$yld` generators | a request inside a generator is planned once; each resume re-evaluates with new data |
| `$try / $catch / $finally`, `$defer` | `MstError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time (the plan stores the error) unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; the pipeline `mellin -> multiply by symbol -> imellin` is recognised as one **Mellin-multiplier operator** (11.1); no transform crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is a signal:
1. *Intrinsic / library signal* with a catalog leaf (`exp`, `sin`, `cos`, `log`, `atan`, `erf`, `erfc`, `Gamma`, `besselj`, `besselk`, `airy`, `hyp1f1`, `hyp2f1`, `meijerg`, `foxh`, `polylog`, `lerch`, density constructors `exponential`, `gamma`, `beta`, `weibull`, `pareto`, `lognormal`) -> matched by section 6 (`PhfExact`, `PhfReverse` or `NamedClass`).
2. *User function used as a signal* `mellin(f, x)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget`, else summarized (`FunctionMstSummary`): a body with control flow becomes a `PiecewiseF` signal, a body with loops/mutation/foreign calls becomes `Opaque`.
3. *Recursive function (SCC)* -> no finite expression: `Numeric` request with the call as the sampled kernel (log-grid transform); summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@mt_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the numeric ladder (7.12) flagged `Numeric`, else error `E16091`.

**Classes (`$cls`).** `$param[...]` fields (and `$pbuf`, `$preg`, ...) read by a signal are **`Parameter`** nodes: a request depending on them is planned as a parametric request, so the class summary records `d symbol / d field` availability (10.1). Typical classes: a probability law (density `f(x; params)`, method `moment(s)`), a scale-invariant kernel (method `symbol(s)`), a Cauchy-Euler operator (`x**2 u'' + a x u' + b u`, method `solve`), a harmonic-sum (Lambert / Dirichlet) generator, a Meijer-G / Fox-H profile. Each `$mtd` gets its own MST/summary keyed by `(impl, method, instantiation)`. A `ClassMstSummary` unions the requests of all methods. Non-parametric fields are `Constant`.

## 4.6 Equations and implicit constructs

| Construct | MST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Multiplicative convolution `conv_m(f, g)`, `integrate(f(t)*g(x/t)/t, t, 0, inf)` | **product of symbols** `F(s) G(s)` on the intersection of strips; closed form when `F G` is a row (evaluate the convolution integral by transforming) | 10, 68-69, 208-209 |
| Mellin correlation `integrate(f(t*x)*g(t), t, 0, inf)` | `F(s) G(1 - s)`; strip `(alpha_f, beta_f) ∩ (1 - beta_g, 1 - alpha_g)` | 70 |
| Product `f(x)*g(x)` | convolution in `s` (Mellin-Barnes integral, 7.9), strip = **Minkowski sum**; closed rows for Gamma-weight and Bessel-K products | 71, 210 |
| Cauchy-Euler ODE `x**2 u'' + a x u' + b u = f(x)` | symbol substitution `x d/dx -> -s` (7.3): `U(s) = F(s)/(s**2 + (1 - a)*s + b)`; **the strip of `U` is the strip of `F` minus the roots**, and the root nearest the line decides the particular solution (7.10) | 64, 304-305 |
| Wedge / sector Laplace PDE `r**2 u_rr + r u_r + u_tt = 0`, crack / corner problem | Mellin in `r`: `U_tt + s**2 U = 0`; exponents from the transcendental equation `sin(2*s*alpha) = ± s*sin(2*alpha)` solved by the solve engine | 32, 306-307 |
| Black-Scholes `V_t + (sigma**2/2) S**2 V_SS + r S V_S - r V = 0` | `V~_tau = [(sigma**2/2)*s*(s + 1) - r*(s + 1)] V~`, solution `exp(tau * ...)`; payoff strips `Re s > 0` (put), `Re s < -1` (call) **select the line of the inverse** | 294-298 |
| Moments / product of independent positive variables | `E[(XY)**(s-1)] = M_X(s) M_Y(s)`, ratio `M_X(s) M_Y(2 - s)`, power `M_X(p*(s-1) + 1)` | 283-292 |
| Harmonic sums `sum_n a_n f(n x)`, Lambert series, `sum_k f(q**k x)` | `A(s) F(s)` (Dirichlet series times base symbol) with the abscissa of `A` intersected into the strip; geometric sums `F(s)/(1 - q**s)` with a **log-periodic pole lattice** | 30, 47, 202, 247-268, 338 |
| Summatory functions `sum_(n<=x) a_n` | **Perron**: `A(s) x**s / s` on `Re s = c > sigma_a`; asymptotics from the poles (residue at `s = 1`, zeros of `zeta`) | 231-235, 263-264 |
| Mellin-multiplier operators (Hardy `1/(1 - s)`, dual Hardy `1/s`, Cesaro `1/(1 - s)`, Stieltjes `pi/sin(pi*s)` with reflection, Riemann-Liouville, Erdelyi-Kober, Weyl) | `Operator` request: the operator is **diagonal in Mellin space**; symbol and strip from the table; composition = product of symbols | 313-319, 63, 67 |
| Fractional-power laws `x**(-alpha)` in learning curves, heavy tails, Benford | `Asymptotic` / `Moment` requests: the rightmost pole of `E[X**(s-1)]` is the tail exponent | 227, 229, 291 |
| Zeta-regularised sums, heat-kernel zeta functions, Casimir sums | **finite part at a pole** of `Gamma(s)*zeta(s - 1)`: planned as an `Asymptotic` request whose answer is the constant term | 351-355 |
| Fast Mellin / Fourier-Mellin image descriptors | `LogGrid` and `FourierMellin` requests; scale invariance of `|M{f}(c + iw)|` as a stamp (7.12) | 218-225 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the MST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to the transform variable | the variable `V` (`x > 0`) | `Signal` | none (class `V`) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | linearity split; strips **intersect** | `Signal` | `Linearity` (3) |
| `a * b` | constant-factor extraction; **power multiplication** `x**a * f`; **logarithm multiplication** `ln(x)**n * f`; harmonic weights; general product (Mellin-side convolution) | `Signal` | 5, 58-59, 71 |
| `a / b` | rational signals (`1/(1 + x)`, `1/(a + x)`, `1/(1 + x**p)`), Hardy-type `(1/x) integral_0^x`, `sin(x)/x`, partial fractions in the symbol for inverse requests | `Signal` | table rows 15-17, 78-92 |
| `a ** b` | powers `x**c` (pure power: `Homogeneous`), `(1 + x)**(-a)`, `(1 - x)**(a-1) H(1 - x)`, `x**b e**(-a x)` | `Signal` / `Homogeneous` | table rows, 72 |
| `f(a*x)`, `f(x/a)` | **scaling**: factor `a**(-s)` or `a**s`, strip unchanged | `Signal` | 4, 55 |
| `f(x**p)`, `f(1/x)` | **argument power**: `F(s/p)/abs(p)`, strip image `p*(alpha, beta)` (7.7), `1/x` reflects | `Signal` | 6, 56-57 |
| `x*diff(f, x)`, `diff(f, x, n)`, `x**n*diff(f, x, n)` | Euler operator / derivative rules; strip shifts by `+n` for the plain derivative | `Signal` | 7-8, 60-64 |
| `integrate(f, t, 0, x)`, `integrate(f, t, x, inf)`, `(1/x)*integrate(f, t, 0, x)` | Hardy-type integration rules, symbol divided by `s`, `-s` or `1 - s` | `Signal` | 9, 65-67 |
| `conv_m(f, g)`, `integrate(f(t)*g(x/t)/t, t, 0, inf)` | Mellin convolution | `Signal` | 10, 68-69 |
| `delta(x - a)`, `delta^(k)(x - a)`, `H(x - a)`, `H(1 - x)` | distribution / truncation atoms | `Distribution` / `PiecewiseF` | 54, rows 12-14, 89-91 |
| `sum_n a(n)*f(n*x)`, `sum_k lam_k*f(mu_k*x)`, `sum_k f(q**k*x)`, Lambert series | harmonic sum, Dirichlet-series symbol | `Discrete` | 30, 47, 247-268 |
| `exp`, `sin`, `cos`, `sinh`, `cosh`, `tanh`, `log`, `atan`, `erf`, `erfc`, `Ei`, `E1`, `Si`, `Ci`, polylog | catalog function of `a*x**p` (parameter unification when scaled) | `Signal` | rows 12-27, 78-138, 174-187 |
| `besselj`, `bessely`, `besseli`, `besselk`, `struveh`, `airy`, `hyp0f1`, `hyp1f1`, `hyp2f1`, `hyperu`, `meijerg`, `foxh`, `mittag_leffler`, Laguerre / Hermite / Legendre weights | special functions: Gamma-quotient symbols (7.5) | `Signal` | 25-27, 139-173, 245-246 |
| `gamma(s)`, `beta(a, b)`, `zeta(s)`, `eta(s)`, `hurwitz`, `lerch`, Dirichlet `L(s, chi)` (symbol side, inverse requests) | Mellin-symbol atoms: class `Y` | `Signal` | 247-268, 323-324 |
| `density(...)`, `E[X**(s-1)]`, `pdf`, `moment` | `Moment` request | `Signal` | 269-293 |
| `abs`, `max`, `min`, `floor`, `frac`, ternary, `$match` | piecewise / truncation / counting functions (`floor(1/x)` is transformable, `floor(x)` is not, leaf 267) | `PiecewiseF` | rows 123-126, 265-268 |
| `x[n]`, `a[i]`, `sum(...)` over an index | discrete coefficient sequences for Dirichlet series | `Discrete` | 247-268 |
| `mellin(...)`, `imellin(...)`, `$eval("mellin ...")`, catalog `M{...}` / `M**(-1){...}` text | **a request** | request | 6.6, 6.7 |
| `ifft(...)`, `fft(...)` over a log-grid | `LogGrid` requests (the FFT itself belongs to the FST) | request | 7.12 |
| `(a, b, c)` tuple, vector field | componentwise symbols | `Signal` | structural |
| class construction, `$await h` | constants / pass-through | by value | 4.4, 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the MST adds no statement kinds, it only recognizes **where a request sits**, what it depends on, and which statement sequences are **Mellin-multiplier operators** (11.1). `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.15) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Sampled data (arrays, buffers) on a geometric grid | `LogGrid` request: the data are `f(x_k)`, `x_k = x_0 e**(k*h)`; algorithm from length and layout (7.12) |
| Coefficient arrays `a[n]` | `Harmonic` request through the Dirichlet-series symbol (7.11) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the MST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of the catalog and the container

*Computed* from [`mellin-transforms.md`](./mellin-transforms.md) (SHA-256 `3df06f01...c227`, 444 lines by the helper, 371 leaves = 264 rows + 107 rules, 5 parts, 13 chapters, 24 groups, 0 parser anomalies, **371 distinct container keys**) and [`mellin-tree-container.md`](./mellin-tree-container.md) (SHA-256 `6c0dc660...178d`, 599 lines). There is **one** tree and **one** catalog (no inverse catalog): both directions run on the same 371 leaves.

**Route legend** (how the MST reaches the leaves; 17 routes). The route of each leaf is a chapter/group-level assignment with an explicit ordinal list (5.4 totals below), **not** a semantic proof.

| route | meaning | reached by |
| :-: | :--- | :--- |
| `DEF` | definition, fundamental strip, analyticity, Bromwich/pointwise inversion, Plancherel, Parseval, Hausdorff-Young, uniqueness, Paley-Wiener, Carlson, Wiener (theorem-like) | **guards and space facts** (7.7), never rewrites |
| `OPR` | operational rules: linearity, scaling, power multiplication, argument power, `x -> 1/x`, logarithm multiplication, Euler operators, derivative and weighted-derivative, integration, convolution, correlation, product theorem | the **rewrite engine** (7.3, `Structural`) |
| `CNT` | strip translation, continuation rule, continuation across poles, behaviour at infinity | continuation engine (7.8) |
| `REL` | relations to bilateral Laplace, Fourier, Laplace, Stieltjes, cosine/sine, Hankel, Dirichlet series; sums are not multiplicative | exponential change of variable and reflection formulas (10.6, 7.2) |
| `TBL` | pair rows: powers, truncated powers, rational and algebraic, logarithmic, exponential, Gaussian, erf, trigonometric/hyperbolic, Gamma/Beta/zeta-based kernels | forward PHF + regex fusion (`PhfExact`, `RegexFusion`); reverse PHF with strip |
| `SPF` | special-function pairs: Bessel/Struve/Airy/Ei, hypergeometric, Mittag-Leffler, Meijer G, Fox H, orthogonal-polynomial weights | **special-function unification** (7.5) |
| `VAL` | numerically checked Mellin *values* (Stefan-Boltzmann, Bose/Fermi integrals, theta sums) and worked applications of the operational rules | pair lookup at a point; `ExactConst` results (7.11) |
| `DIR` | Dirichlet series of arithmetic functions as Mellin transforms of harmonic sums | harmonic-sum rung (7.11) |
| `PRB` | probability densities as moment functions; products, ratios, powers of random variables | `Moment` requests (7.14) |
| `SCI` | PDE (Euler, wedge, crack), finance (Black-Scholes, Asian, Dufresne), number-theory / physics applications | `Euler` requests (4.6), solve/limits hand-offs |
| `OPS` | Mellin-multiplier operators: Hilbert/Hardy-Hilbert, Hardy, dual Hardy, Cesaro, Riemann-Liouville, Erdelyi-Kober, Weyl | `Operator` requests (4.6) |
| `MBA` | Mellin-Barnes: Cahen-Mellin, Barnes lemmas, Ramanujan master theorem, Meijer G definition / convergence / convolution, Slater, Lindelof sums, saddle-point context | Mellin-Barnes rung (7.9) |
| `ASY` | asymptotics: singularity-to-asymptotics dictionary, direct and converse mapping, harmonic-sum asymptotics, digital sums, divide-and-conquer | asymptotic rung (7.10) |
| `NUM` | numerics: log-grid transform, accuracy, fast inversion, convolution by FFT, scale invariance, Fourier-Mellin invariants, neural layers, saddle-point inversion | numeric ladder (7.12) |
| `NTH` | analytic number theory: Tauberian, Perron formulas, Riemann functional equation, theta / cusp-form / Hecke / xi, Euler product, Dirichlet convolution, partitions, Lindelof function | Perron planner (7.11), series hand-off |
| `ZRG` | zeta regularization, Euler-Maclaurin equivalence, heat-kernel zeta, regularised determinant, Casimir | finite-part planner (4.6), series hand-off |
| `DST` | multidimensional, Fourier-Mellin on the plane, distributions with compact support, radial and polar forms | distribution rung (7.6), n-D (7.13) |

**Totals per route** (*computed*, leaves = rules + rows): `TBL` 92 (4 + 88), `SPF` 41 (2 + 39), `VAL` 30 (0 + 30), `PRB` 26 (1 + 25), `OPR` 25 (25 + 0), `MBA` 24 (6 + 18), `DIR` 22 (0 + 22), `DEF` 18 (16 + 2), `NTH` 18 (15 + 3), `SCI` 16 (0 + 16), `REL` 14 (9 + 5), `ASY` 12 (3 + 9), `NUM` 11 (11 + 0), `OPS` 7 (0 + 7), `DST` 6 (6 + 0), `ZRG` 5 (5 + 0), `CNT` 4 (4 + 0); sum **371** (107 rules + 264 rows). The 107 **rule leaves** therefore split as 25 property-rewrite rules (`OPR`, the rewrite system of 7.3), 4 continuation rules, 16 theorem-like statements (guards and facts, 7.7), 9 transform-relation rules, 6 Mellin-Barnes rules, 3 asymptotic rules, 11 numeric rules, 6 distribution/multidimensional rules, 5 regularisation rules, 15 number-theory rules, 1 probability rule, 4 pair-style rules, 2 special-function rules.

| branch | chapter | leaves | rule | row | route mix (*computed*) |
|:---|:---|---:|---:|---:|:---|
| P01.C01 | Core Mellin Definitions & Operational Rules | 12 | 12 | 0 | `OPR` 8, `DEF` 3, `REL` 1 |
| P01.C02 | Mellin Transform Pairs Table | 16 | 0 | 16 | `TBL` 13, `SPF` 3 |
| P02.C01 | Advanced Mellin Asymptotic & Analytic Theorems | 4 | 4 | 0 | `MBA` 2, `ASY` 2 |
| P02.C02 | Advanced Mellin Table | 4 | 0 | 4 | `SCI` 1, `SPF` 1, `NTH` 1, `ASY` 1 |
| P03.C01 | Core Rules (definition, strip, inversion theorems, relations) | 19 | 19 | 0 | `DEF` 9, `REL` 7, `DST` 3 |
| P03.C02 | Mellin Operational Rules | 23 | 23 | 0 | `OPR` 17, `CNT` 4, `ASY` 1, `TBL` 1 |
| P03.C03 | Extended Mellin Transform Pairs Table | 96 | 0 | 96 | `TBL` 61, `SPF` 35 |
| P03.C04 | Additional Elementary and Logarithmic Pairs Table | 14 | 0 | 14 | `TBL` 14 |
| P03.C05 | Statistical Physics and Theta-Type Mellin Values Table | 15 | 0 | 15 | `VAL` 15 |
| P03.C06 | Worked Operational Applications Table | 15 | 0 | 15 | `VAL` 15 |
| P04.C01 | Core Rules (numerics, images, ML, number theory) | 29 | 29 | 0 | `NTH` 15, `NUM` 10, `SPF` 2, `TBL` 1, `PRB` 1 |
| P04.C02 | Dirichlet Series, Probability, Transform Relations, Finance, Mellin-Barnes and Harmonic Sum Table | 104 | 0 | 104 | `PRB` 25, `DIR` 22, `MBA` 18, `SCI` 15, `ASY` 8, `OPS` 7, `REL` 5, `NTH` 2, `DEF` 2 |
| P05.C01 | Core Rules (zeta regularization, saddle point, further theorems) | 20 | 20 | 0 | `ZRG` 5, `MBA` 4, `DEF` 4, `DST` 3, `TBL` 2, `NUM` 1, `REL` 1 |
| **total** | 13 chapters, 24 groups | **371** | **107** | **264** | |

**Large groups** (24 groups; the two chapters with several): P03.C03: powers / rational / algebraic 15, logarithms and inverse trigonometric 10, exponentials / Gaussians / erf 15, trigonometric and hyperbolic (Abel-summed) 21, Bessel / Struve / Airy / exponential-integral 22, Meijer G / Fox H / orthogonal weights 13. P04.C02: Dirichlet series 22, probability densities 25, sciences (PDE, finance, number theory, transform relations, operators, Mellin-Barnes in Feynman integrals) 27, Mellin-Barnes / Barnes lemmas / Ramanujan 17, harmonic sums / singularity analysis / convexity 13.

**Heuristic text markers** (*computed*, a leaf counted once per marker): `Gamma(` 199 leaves, `zeta(`/`eta(`/`beta(` 73, `sin(pi*`/`cos(pi*` kernels 48, `(1/(2*pi*i))` contour-integral form 27, Bessel/Struve/Airy 27, Meijer/Fox 15, `Dirichlet`/`Lerch`/`Hurwitz` 13, hypergeometric `0F1/1F1/2F1/U` 8. **Strip texts** of the 264 rows (*computed*, text heuristic): left-bounded `Re(s) > a` 85, two-sided `a < Re(s) < b` 73, right-bounded `Re(s) < b` 14, entire (`all s`, `entire`) 5, no strip stated (values, identities, applications) 87. The strip column is parsed into a `MelStripExpr` (bounds as expressions of the bound parameters, e.g. `max(0, -Re(a))`, `abs(Re(nu))`) by the generator and checked at instantiation; it is never part of a regex.

**Catalog observations used by the engine** (*computed* or read, each is also an open item in 18.6): (a) **no duplicate container keys** (371 distinct), so no convention-label scoping is needed for forward keys, unlike the Fourier trees; (b) **12 rows share a Mellin-symbol text with another row and differ only by strip** (6.9); (c) the catalog states the strip of `f(x**p)` once as "divided by p" (leaf 56) and once as "scales it by p" (leaf 72); the pair rows (`1/(1 + x**p)`: `0 < Re(s) < p`) confirm **multiplication**: `1/(1 + x)` has strip `(0, 1)` and `1/(1 + x**2)` has `(0, 2)`; the engine uses the **multiplication rule** (7.7) and reports the leaf-56 wording as a catalog defect.

---

# 6. THE MATCHING ENGINE (MELLIN TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete`-without-coefficients | `O(1)` | no match needed (constant: factored by linearity; discrete: harmonic planner 7.11) |
| 2 | **Forward PHF** on canonical key32 (container section 7), then canonical-hash verification (constants `a, b, p, nu, mu, lam, q` bound as *parameters* of the leaf, not compared by value); **for an inverse request or a reflection lookup, the reverse index** on the key of the symbol-side text **together with the strip class** (6.9) | `O(1)`, <= 2 probes | `PhfExact` / `PhfReverse` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (affine power argument, equality marker, positive constants, Gamma-quotient unification) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference -> `lookup_name` (special-function and density constructors) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, constant multiple, power product, argument power, derivative, Hardy integral, Mellin convolution, harmonic sum) | `O(1)` | `Structural` |
| 6 | `@mt_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (rational symbol -> partial fractions / residue; `exp(c*t)` structure -> Laplace; oscillatory kernel -> Fourier; Bessel kernel -> Hankel; expansion request -> series/limits; defining integral -> IST) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.12) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16091` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`catalog-function(a*x**p)`, `x**b * f`, `ln(x)**n * f`, `f(x) * f(x)`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and *non-regular* conditions specific to Mellin matching (the argument `a*x**p` has constants `a > 0`, `p != 0`; two parameter lists of a Gamma quotient unify; strips intersect to a non-empty set; a convolution's two symbols share a line; a harmonic-sum frequency sequence `mu_k` is increasing) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the MST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "mt:" kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "V"        # the transform variable x (> 0)
             | "C"        # constant w.r.t. the variable (any)   | "C0" "C1" "Cm1" "Ch" "Ci"   # value-specialized: 0, 1, -1, 1/2, imaginary
             | "A"        # power-affine in V: c*V**p with c a positive constant, p a nonzero constant (scaling + argument-power trigger)
             | "X"        # pure power V**a with a constant a (strip empty: Homogeneous; or a factor of a product)
             | "E"        # exp(-A): e**(-a*x**p), the Gamma family
             | "Eg"       # exp(+A) / growing exponential: no strip (E16092 unless damped)
             | "R"        # rational function of V (Beta / pi/sin family, partial fractions)
             | "Rp"       # (1 + A)**(-a) and x**b*(1 + A)**(-a): the Beta family
             | "Lg"       # logarithmic factor ln(V)**n, ln(1 + A), ln(abs(1 - V))
             | "T"        # sin / cos / sinh / cosh / tanh of an A-argument (trigonometric kernels)
             | "H"        # truncation / tail: H(1 - V), H(V - 1), x**a*H(1 - x), (1 - V)**(a-1)*H(1 - V)
             | "W"        # window: indicator of [a, b], piecewise power of bounded support
             | "D"        # Dirac family: delta(V - a), delta^(k)(V - a)
             | "Z"        # sum over an index n or k: harmonic sum, Lambert series, geometric sum
             | "K"        # special function of an A-argument: Bessel, Struve, Airy, erf, Ei, E1, Si, Ci, polylog, hypergeometric, Mittag-Leffler
             | "Gw"       # Gamma-weight / Laguerre / Hermite / Jacobi orthogonal weight times a power
             | "S"        # sum of catalog-class terms (linearity candidate)
             | "Y"        # symbol-side expression (inverse requests, reflection lookups): Gamma quotient, pi/sin, zeta products
             | "G"        # general unclassified signal sub-expression
             | "U"        # unclassified
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fhar, Fbeta, Fsq)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n
```

The class lattice used by verify is `V < A`, with `E`, `Rp`, `H`, `W`, `D`, `T`, `Lg`, `K`, `Z` as separate branches, `X` above `V` (only as a factor), `S` above sums, and `G` above all (a `G` node can later be proved `A`/`E`/`H` and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `exp(-3*x**2)` | `pow/2 V C2` -> `A`; `mul/2 C3 ...`; `call:exp/1 neg(A)` -> **`Kexp_pow`** (row `e**(-a*x**2)`, `a = 3`) |
| `x**2 * exp(-3*x)` | `pow/2 V C2` -> `X`; `call:exp/1 neg(mul(C3,V))` -> `E`; `mul/2 X E` -> **power-multiplication fusion** (`Fpow`), then the scaling rule on the `E` core |
| `1/(1 + x)**2` | `add/2 C1 V` -> `A`; `pow/2 A Cm2` -> `Rp` -> **`Kbeta`** (row `(1 + x)**(-a)`, `a = 2`) |
| `1/(1 + x) * 1/(1 + x)` (as a *product*) | `div/2 C1 A` -> `Rp`; `mul/2 Rp =` -> **`F_sq`** (hash-cons equality): merge-algebra gives `(1 + x)**(-2)` (product theorem needed only if the factors differ) |
| `conv_m(1/(1 + x), 1/(1 + x))` | `div/2 C1 A` -> `Rp`; `call:conv_m/2 Rp =` -> **`Fsqconv`** (marker): symbol `(pi/sin(pi*s))**2`, strip `(0, 1)` (Example C, 17.3) |
| `sum_n exp(-n*x)` | `mul/2 V Cn`-type index line -> `A` per term; `call:exp/1 neg(A)` -> `E`; `sum/2 E idx` -> **`Fhar`** harmonic sum, symbol `Gamma(s)*zeta(s)` (row 247) |
| `besselk(0, x)` | `call:besselk/2 C0 V` -> `K` -> **`K` row `K_nu(a*x)`** (`nu = 0`, `a = 1`: `2**(s-2)*Gamma(s/2)**2`) |
| `H(1 - x) * (1 - x**2)**(-1/2)` | `sub/2 C1 V` ...; `pow/2 A Cm1h` -> `Rp`; `call:H/1 ...` -> `H`; `mul/2 H Rp` -> **`K` row `H(1 - x)*(1 - x**2)**(-1/2)`** (`(sqrt(pi)/2)*Gamma(s/2)/Gamma((s+1)/2)`) |

## 6.4 Compiling the rule automaton (`MstRuleAutomaton`)

At build time the Mellin tree (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[VA]`); `U` accepts any signal class.
- **Pattern generation from catalog text**: catalog expressions use `x` for the variable, `a, b, c, p, nu, mu, lam, q, n, m, x_0` for constants and `sum_(n>=1)` for index variables; the generator tokenizes the expression, maps constants to `C`, `x` to `V`, `a*x**p` to `A`, `f(x)`/`g(x)` to `G`/`U`, and moves each parenthesized side condition (`(a > 0)`, `(Re(a) > 0)`, `(p > 0)`, `(0 < a < 1)`, `(abs(phi) < pi)`) into a **`DomainGuard`** attached to the leaf and the strip clause into the leaf's **`MelStripExpr`**; neither is part of the regex. The catalog has **no pipe-truncated cells** (the helper reports 0 anomalies; the Meijer G rows use the escaped `\|`), so unlike the Fourier mirror there is nothing to repair; a cell that ends in a dangling operator would still be **rejected by the generator** (build-time format error carrying container error `E8318`), never compiled.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `x**a * e**(-x)` (Gamma weight, row 171) loses to `e**(-x)` (`a = 0`) only by the literal-exponent test.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **power-affine test** (`c > 0` constant, `p != 0` constant), **positivity test** (`a > 0`, `Re(a) > 0` by the type/range facts), **unification test** for special functions (7.5), and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 264 pair rows (all compiled as patterns; the 87 value/identity/application rows are keyword- or shape-matched) against `RegexLimits.max_set_patterns = 4096` -> `ceil(264 / 4096) = 1` shard; the 107 rule leaves are structural combinators (not flat patterns); the hot set holds only the fusion-trigger transitions (target: tens of patterns). Every special-function constructor name has only a name pattern in the `name-*` shard.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the tree SHA-256 (container `6c0dc660...`, catalog SHA in section 19).

### Built-in fusion families (each target is a catalog leaf, a rule, or a property chain)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / chain (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, U)` | `Linearity` (leaf 3) | `C` free of `V` |
| Scaling | `call:F(mul(C, V))`, `call:F(div(V, C))` | table leaf `F` + `Scaling` (4, 55): `a**(-s) F(s)` | `a > 0` constant |
| Power multiplication | `mul(X, G)`, `mul(V, G)`, `mul(pow(V, C), G)` | `Power Multiplication` (5, 58): `F(s + a)`, strip shifted by `-Re(a)` | exponent constant |
| Argument power | `call:F(pow(V, C))`, `call:F(div(C1, V))` | `Argument Power` (6, 56): `F(s/p)/abs(p)`, strip `p*(alpha, beta)` | `p != 0` constant |
| Logarithm multiplication | `mul(pow(call:log(V), Cn), G)`, `mul(call:log(V), G)` | `Logarithm Multiplication` (59): `F^(n)(s)` by the derivative GST in `s` | `n >= 0` integer |
| Euler operator | `call:diff(G, V)` times `V`, `mul(V, call:diff/2 G V)` | `Euler Operator` (7, 60-61): `(-s)**n F`; with shift `(a - s)` | boundary terms vanish (7.7) |
| Derivative | `call:diff/2 G C`, `mul(pow(V,Cn), call:diff/3 G V Cn)` | `Derivative Rule` (8, 62), `Weighted Derivative` (63-64) | guaranteed strip shift `+n` |
| Hardy-type integral | `call:integral(0..V)/1 G`, `call:integral(V..inf)/1 G`, `mul(div(C1,V), call:integral(0..V))` | `Integration` (9, 65-67): `-F(s+1)/s`, `F(s+1)/s`, `F(s)/(1-s)` | strip side conditions `Re s < 0`, `Re s > 0`, `Re s < 1` |
| Mellin convolution | `call:conv_m/2 G G`, `call:integrate(mul(f(t), g(div(V,t))), t, 0, inf)` | `Mellin Convolution` (10, 68-69): product of symbols | common strip non-empty |
| Product of two catalog functions | `mul(K, K)` | `Product Theorem` (71): Barnes integral; closed rows for `e**(-x)*e**(-x)`, `x**a e**(-x)` pairs | Minkowski-sum strip |
| Square (equality) | `mul(U, =)`, `call:conv_m/2 U =` | squared row (`(1 + x)**(-2)` from the `(1 + x)**(-a)` family; `F**2` for the convolution) | hash-cons equality |
| Harmonic sum | `sum(call:F(mul(Cn, V)), idx)`, `sum(mul(C, call:F(mul(Cmu, V))), idx)` | `Harmonic Sum Theorem` (30, 338): `(sum lam_k mu_k**(-s)) F(s)`; Dirichlet rows 247-268 | Dirichlet abscissa vs strip |
| Geometric (q-) sum | `sum(call:F(mul(pow(Cq, idx), V)), idx)` | `F(s)/(1 - q**s)` (row 202): log-periodic pole lattice | `0 < q < 1` |
| Truncated / tail power | `mul(pow(V, C), call:H(sub(C1, V)))`, `... call:H(sub(V, C1))` | rows 13-14, 89-90: `1/(s + a)`, `-1/(s + a)`; `Beta` truncation row `(1 - x)**(a-1) H(1 - x)` | `Re(a)` guards |
| Gamma family | `call:exp(neg(A))`, `mul(X, call:exp(neg(A)))` | `e**(-a*x**p)`, `x**b e**(-a x**2)`: `Gamma(s/p) a**(-s/p)/p` | `a > 0`, `p > 0` |
| Beta family | `pow(add(C1, A), neg(Ca))` (with optional `X` factor) | `(1 + x**p)**(-a)`, `x**b/(1 + x**p)**a`: `(1/p) B((s+b)/p, a - (s+b)/p)` | `a > 0`, `p > 0` |
| Special-function family | `call:F(A)` for `F` in the `K` set; `call:meijerg`, `call:foxh` | unification (7.5): one Gamma-quotient symbol, parameters bound | parameter guards |
| Sum of catalog terms | `add(K, K)`, `add(S, K)` | `Linearity` | each term transformable; **strips must intersect** (7.7) |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST and FST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The MST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.{}]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= mellin|imellin|M|M\*\*\(-1\)|conv_m|Re|inf|H|delta
```

The catalog's operator spellings `M{f(x)}(s)`, `M**(-1){F(s)}(x)` are parsed as request nodes (`{...}` groups the argument, the trailing `(s)` names the output variable; an optional `, c = 1.5` names the inversion line). `inf` is a keyword only inside bounds. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16096`). Because only linear-time engines are used, hostile text cannot trigger ReDoS. The strip may be stated in the text (`mellin("exp(-x)", x, s, strip = "0 < Re(s)")`): it is then a **guard to prove**, never an assumption.

## 6.7 Intrinsic binding table (`MstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to tree leaves, for leaves that cannot be recognized from shape alone (`SCI`, `NTH`, `NUM` entries):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `mellin`, `imellin`, `mellin_moment`, `mellin_conv`, `mellin_asymptotic`, `meijerg`, `foxh`, `perron`, `mellin_grid`, `fftlog`, `mellin_nd`, `fourier_mellin`, `$eval("mellin ...")`, `$mt` (**PENDING CONVENTION**) |
| Special functions | `gamma`, `beta`, `erf`, `erfc`, `besselj/y/i/k`, `struveh`, `airy_ai`, `expint`, `si`, `ci`, `hyp0f1`, `hyp1f1`, `hyp2f1`, `hyperu`, `mittag_leffler`, `polylog`, `lerch`, `hurwitz_zeta`, `zeta`, `eta`, `dirichlet_beta`, Laguerre / Hermite / Legendre / Jacobi weights (rows 139-173, 245-246) |
| Arithmetic functions | `mobius`, `euler_phi`, `sigma_k`, `divisor`, `von_mangoldt`, `liouville`, `omega`, Dirichlet characters `chi` (rows 247-268, leaves 230-244) |
| Densities | `exponential`, `gamma_dist`, `beta_dist`, `beta_prime`, `weibull`, `pareto`, `inv_gamma`, `lognormal`, `half_normal`, `half_cauchy`, `chi2`, `f_dist`, `stable_positive`, `mittag_leffler_dist`, `zipf` (rows 269-293) |
| Operators | `hardy`, `hardy_dual`, `cesaro`, `stieltjes`, `rl_integral`, `erdelyi_kober`, `weyl`, `hilbert` (rows 313-319) |
| Advanced math | `$std::advmath` calculus/limits/series, diffeq (Euler, wedge, crack, Black-Scholes) |
| Statistics / finance | `$std::stats` moment generators, Black-Scholes, Asian options (rows 294-303) |

A signal intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `mellin-regex.csv`, `mellin-regex-sets.csv`, `mellin-id-map.md`. **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** The catalog has no id column, so the MST allocates ids by the word layout `word32 = bank << 16 | pid` with **`bank = 0x0018`** (**PENDING CONVENTION**: the FST proposes `0x0010`/`0x0011`, the IST `0x0000`; the Mellin bank only has to differ from the others) and `pid = block << 8 | slot`, where `block` = global chapter index in catalog order and `slot` = position of the leaf in its chapter, appended **never reused**. The 13 chapters take blocks `0x00..0x0C`; the largest chapter (P04.C02, 104 leaves) fits one block, so the *wide-chapter rule* (`ceil(n/256)` blocks) never triggers. 243 blocks remain free. A regex hit carries the permanent id, resolved to the leaf through the tree's `pid_to_leaf[]` table, then to the 8-byte hot leaf; ordinals change on rebuild, ids do not.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7) |

## 6.9 Forward and reverse keys: how inverse requests are matched `[TEC]` (Mellin instantiation)

TEC 6.9 keeps **one PHF per tree** and adds a **reverse index** keyed by the result text. For Mellin the key must be **`(canonical symbol text, strip class)`**, because the symbol alone does not determine the function (1.1). The MST therefore instantiates `TecPairIndex { fwd_phf, rev_index }` as follows:

- **Forward key** = key32 of the canonical function-side text (`e**(-a*x**2)`), unique over all 371 leaves (*computed*: 371 distinct keys, 0 collisions).
- **Reverse key** = key32 of the canonical **symbol-side text with the strip clause removed**, *plus* a strip-class byte `{left-bounded, right-bounded, two-sided, entire}` and the **ordered interval** `(alpha, beta)` after parameter binding. *Computed* over the 264 rows (text heuristic): 252 distinct symbol texts, **10 symbol texts shared by 2 to 4 rows (12 extra rows)**; every shared text is disambiguated by the strip, and none is a catalog defect:

| Shared symbol | Rows (leaf ordinals) and strips |
| :--- | :--- |
| `pi/(s*sin(pi*s))` | `ln(1 + x)` on `-1 < Re(s) < 0` (18); `ln(1 + 1/x)` on `0 < Re(s) < 1` (93) |
| `Gamma(s)*zeta(s)` | `1/(e**x - 1)` on `Re(s) > 1` (23); `1/(e**x - 1) - 1/x + 1/2` on `-1 < Re(s) < 0` (127); two more `Re(s) > 1` rows (136, 247) |
| `Gamma(s)` | `e**(-x) - 1 + x` on `-2 < Re(s) < -1` (109); the exponential law on `Re(s) > 0` (269) |
| `-Gamma(s)*sin(pi*s/2)/s` | `Si(x)` on `-1 < Re(s) < 0` (151); `si(x)` on `0 < Re(s) < 1` (153) |
| `K**(s+1)/(s*(s+1))` | put payoff `Re(s) > 0` (295); call payoff `Re(s) < -1` (296) |
| `Gamma(s)*zeta(s)**2`, `Gamma(s+a)`, `Gamma((s+1)/2)/(sqrt(pi)*s)`, `2**(s-2)*a**(-s)*Gamma(...)*Gamma(...)`, Hardy multiplier `1/(1-s)` | pairs of rows with the same strip: *equal results required* (two routes to one function, e.g. `K_nu` and the Meijer row) |

- A reverse hit with several candidates whose strips *differ* is resolved by the **line `c`** of the request (it must lie in exactly one candidate strip); if the request gives no line, the planner **asks for it**: with `MstConfig.default_line = Center` it takes the center of the leftmost strip that contains an admissible line and records the choice in the trail (`FstStep` analogue, 7.10); with `strict` it raises `E16095`.
- A reverse hit with several candidates whose strips *coincide* must give equal results after parameter unification (7.5); a divergence is a catalog defect reported at build time.
- **Reflection lookups** (the Laplace / Stieltjes / cosine / sine / Hankel multipliers of `REL`, leaves 48-51, 308-312) use the same index on the *reflected* symbol `G(1 - s)` or `G(2 - s)`; the strip image is part of the key transformation (10.6).

---

# 7. THE TECHNIQUE LADDER AND THE MELLIN INSTANTIATION OF THE TRANSFORM-ENGINE CORE

## 7.1 Order, rung contract and early exit

A request that is not satisfied directly by an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified closed form, expansion or log-grid program), **Reduced** (a new, strictly simpler sub-request; the rung's identity is recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable". Rung number = `MstTechnique` value + 1.

| # | Rung (`MstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 1 | `Table`: forward PHF / reverse PHF with strip / regex flat match (7.4) | signal (or symbol) head matches a leaf | no |
| 2 | `Linearity`: sums and constant factors; **strips intersect** (7.3) | `add`/`sub`/`mul(C, U)` at the root | no |
| 3 | `Power`: `x**a * g` (7.3) | `mul(X, G)` | no |
| 4 | `Scaling`: `g(a*x)`, `g(x/a)` (7.3) | catalog `F` with a scaled argument | no |
| 5 | `ArgPower`: `g(x**p)`, `g(1/x)` (7.3) | `A`-class argument with `p != 1` | no |
| 6 | `Euler`: logarithm multiplication, Euler operators, derivatives, weighted derivatives (7.3) | those wrappers | yes |
| 7 | `Integration`: Hardy-type and running integrals (7.3) | those wrappers | yes |
| 8 | `ProductConv`: Mellin convolution, correlation, products, squares (7.5) | two non-constant factors, `conv_m` | yes |
| 9 | `Harmonic`: harmonic / Dirichlet / q-sums, Perron (7.11) | `Z`-class node, summatory functions | yes |
| 10 | `Special`: Gamma-quotient unification, Meijer G / Fox H identification (7.5) | class `K`, `Gw`, `Y` with Gamma factors | yes |
| 11 | `Continuation`: meromorphic continuation across poles with pole bookkeeping (7.8) | request line or point outside the strip | yes |
| 12 | `Barnes`: Mellin-Barnes contour, pole-family separation, closing decision (7.9) | `Barnes` kind; inverse of a Gamma quotient | yes |
| 13 | `Residue`: inversion by residue sums, rational symbols by partial fractions (7.10.2) | inverse of meromorphic symbols | yes |
| 14 | `Asymptotic`: expansion at `0+` / `+inf` by the poles of the symbol (7.10.1) | `Asymptotic` kind, or a plan needing a growth exponent | yes |
| 15 | `Distribution`: atoms, homogeneous powers, Abel regularisation (7.6) | non-absolutely-convergent signals, `D`/`X` classes | yes |
| 16 | `Sibling`: Laplace / Fourier / Hankel hand-off through the exponential change of variable (10.6) | `exp`-structured, oscillatory or Bessel-kernel signals | yes |
| 17 | `Integral`: defining integral through the IST (10.2) | table miss, Mellin-type integral | yes |
| 18 | `Numeric`: contour quadrature / log-grid ladder (7.12) | all above `Pass`, or cost model says cheaper | no (always last in the symbolic wish) |

**Direction-specific entry.** *Forward*: rungs 1-8, then 10, 15, 16-18 (rung 9 for `Z`-class signals, 11 only when a point/line outside the strip is requested). *Inverse*: rung 1 with the reverse key **and the line `c`**, then 2-7 (the same wrapper table read in the opposite direction, 7.10.2), 13 for meromorphic symbols, 12 for Gamma quotients, 15 for distribution symbols, 16-18. *Asymptotic*: rung 14 first, which calls rungs 1, 10 and 11 for the pole table. *Moment*: rungs 1, 8, 10 with `Moment`-specific strips (7.14). *Ill-conditioned numeric inverse* (decay of `F` on the line too slow, non-analytic `f(e**u)*e**(c*u)`): rung 18 with the conditions of 7.12.

**Reduction measure.** Every `Reduced` step must lower a well-founded measure `mu(request) = (wrapper_depth, node_count, reflect_budget_left, cont_budget_left)` in lexicographic order. A rung that cannot show a decrease returns `Pass`. This is the *global termination guard*; with it the ladder runs at most `ladder_budget` rung applications (target default 256 per request) before `E16097`. Two rungs can raise `node_count`: `Sibling` (reflection formulas such as `M{L f}(s) = Gamma(s) M{f}(1 - s)` produce a *reflected* sub-request) and `Continuation` (adds the subtracted terms). They are guarded by `reflect_budget` (start 1: the reflection is an involution, applying it twice returns the original, so a second application is a cycle) and by `cont_max_poles` (finite pole budget, 7.8).

---

## 7.2 `[TEC]` Convention registry and automatic conversion (Mellin instantiation)

TEC 7.2 defines the registry mechanism (labels, conversion `T'(w') = m * T(c * w')`, atom scaling rules, request-convention priority, contour direction from the registry). The Mellin entries are:

**Definition (catalog label A).** `M{f}(s) = integral(0..inf) x**(s-1) f(x) dx`, inverse `f(x) = (1/(2*pi*i)) integral(c - i*inf .. c + i*inf) x**(-s) F(s) ds`, `c` in the strip. The `TecConvention` pair `(ca, cb)` is used as: `cb = +1` standard kernel `x**(s-1)`, `cb = -1` reflected kernel `x**(-s-1)`; `ca` = normalisation exponent (`ca = 1`: no scale, as in A; `ca = 0`: the unitary scale `1/sqrt(2*pi)`); `MelConventionExt` adds the kernel offset and the unitary line.

| label | name | kernel and scale | `TecConvention` / ext | strip of the converted symbol | Parseval / Plancherel constant |
| :-: | :--- | :--- | :--- | :--- | :--- |
| A | catalog standard (**default**) | `x**(s-1)`, scale 1, inverse `1/(2*pi*i)` | `ca = 1, cb = +1`, `off = 0` | `(alpha, beta)` | `integral abs(f)**2 x**(2c-1) dx = (1/(2*pi)) integral abs(F(c+it))**2 dt` |
| B | probability / moment form `E[X**s]` | `x**s` | `ca = 1, cb = +1`, `off = +1` | `(alpha - 1, beta - 1)` (`T_B(s) = F(s + 1)`) | as A at the shifted line |
| C | reflected kernel (`M{f(1/x)}`) | `x**(-s-1)` | `ca = 1, cb = -1`, `reflect = 1` | `(-beta, -alpha)` (`T_C(s) = F(-s)`) | as A |
| D | unitary on the line `c` (Plancherel) | `x**(c - 1 + i t) / sqrt(2*pi)`, function of real `t` | `ca = 0, cb = +1`, `line_c = c` (default `1/2`) | the **line** `Re s = c` must lie in the strip, else `E16095` | `integral abs(f)**2 x**(2c-1) dx = integral abs(T_D)**2 dt` |
| E | general | `(off, reflect, scale, line_c)` | any | image of the strip under `s -> (+-1)*(s + off)` | derived |

**Conversion** `A -> label` is **substitution in `s`** with the strip mapped by the same affine map: `A -> B`: `s' = s - 1` (`T_B(s') = F(s' + 1)`, strip shifted by `-1`); `A -> C`: `s' = -s` (strip reflected); `A -> D`: `s = c + i*t'`, scale `1/sqrt(2*pi)`, the strip collapses to the chosen line. Because `s` enters only through the symbol, **no atom scaling rules are needed except for line transforms** (7.6): a homogeneous power's `2*pi*delta(t)` on the line keeps its weight under shift and reflection (`delta(-t) = delta(t)`) and picks up `sqrt(2*pi)` under D. Exact checks (numbers *checked*): for `f = e**(-x)` at `c = 1`, `w = 0.7`, `M_A{f}(1 + 0.7i) = Gamma(1 + 0.7i) = 0.67282539 - 0.20285244i`, and the **Fourier route of 10.6** (`F_A{f(e**(-t)) e**(-t)}(0.7)`, convention A of the FST) gives `0.67282539 - 0.20285244i` (difference `< 1e-12`); the moment form `T_B(1.5) = E[X**1.5] = F(2.5) = Gamma(2.5) = 1.32934`.

**Request convention.** In priority order: an explicit field (`MstConfig.convention`, per-call argument; spelling **PENDING CONVENTION**), an annotation in `$eval` text (`M_B{...}`, `M**(-1)_D{...}`), the callee's documented convention (the density constructors of `$std::stats` return `E[X**(s-1)]`-form moment functions, label A, as the catalog's rows 269-293), else **A**. A convention is **never inferred from numeric values**. Operands of one theorem must share a convention (`E16094` if a conversion or a strip-map rule is missing, or if two operands' strips do not intersect after conversion).

**Closing direction depends on the convention.** For the inverse integrand `x**(-s) F(s)` of A, `abs(x**(-s)) = x**(-Re s)`: closing **left** (poles to the left of the line) produces the series in **positive powers of `x`** (expansion at `0+`), closing **right** the series in `x**(-b_k)` (expansion at `+inf`), the choice itself being decided by the growth of `F` (7.9). The registry gives the rule for B (`x**(-s-1)`: left sum has an extra `x**(-1)`) and C (left and right exchanged); the residue hand-off takes this from the registry, never from the catalog text of one row.

---

## 7.3 `[TEC]` The property application engine: a rewrite system with termination (Mellin instantiation)

**Wrappers.** A signal expression is parsed (Stage A/B) into a *property chain* around a core. Wrapper kinds, the catalog rules that implement them (leaf ordinals), and the **strip image** (the part with no TEC counterpart, formalised in 7.7 and 8.1); `(alpha, beta)` is the strip of the wrapped function `g`, `G = M{g}`:

| Wrapper `P[g]` | Rewrite `M[P[g]] -> Phi_P(G)` | Leaf | Strip of the result |
| :--- | :--- | :-: | :--- |
| sum / constant `a*g + b*h` | `a G + b H` | 3 | **intersection** `(max alpha, min beta)` |
| scaling `g(a*x)`, `g(x/a)`, `a > 0` | `a**(-s) G(s)`, `a**s G(s)` | 4, 55 | unchanged |
| power multiplication `x**a g` | `G(s + a)` | 5, 58 | **shifted** `(alpha - Re a, beta - Re a)` |
| argument power `g(x**p)` | `G(s/p)/abs(p)` | 6, 56 | **multiplied**: `p > 0`: `(p*alpha, p*beta)`; `p < 0`: `(p*beta, p*alpha)` |
| reflection `g(1/x)` | `G(-s)` | 6, 57 | **reflected** `(-beta, -alpha)` |
| logarithm multiplication `(ln x)**n g` | `G^(n)(s)` (derivative in `s`) | 59 | unchanged |
| Euler operator `(x d/dx)**n g` | `(-s)**n G(s)` | 7, 60 | unchanged (boundary terms vanish, below) |
| shifted Euler `(x d/dx + a) g` | `(a - s) G(s)` | 61 | unchanged |
| derivative `g^(n)` | `(-1)**n Gamma(s)/Gamma(s - n) G(s - n)` | 8, 62 | `(alpha + n, beta + n)` **guaranteed** (maximal strip may be larger, found by `Table`/continuation) |
| weighted derivative `x**n g^(n)` | `(-1)**n Gamma(s + n)/Gamma(s) G(s)` | 63-64 | unchanged |
| integration from 0 `int_0^x g` | `-G(s + 1)/s` | 9, 65 | `(alpha - 1, beta - 1)` intersected with `Re s < 0` |
| integration to `inf` `int_x^inf g` | `G(s + 1)/s` | 9, 66 | `(alpha - 1, beta - 1)` intersected with `Re s > 0` |
| Hardy `(1/x) int_0^x g`; dual `int_x^inf g(t) dt/t` | `G(s)/(1 - s)`; `G(s)/s` | 67 | `(alpha, beta)` intersected with `Re s < 1`; with `Re s > 0` |
| Mellin convolution `g *_* h` | `G H` | 10, 68-69 | **intersection** |
| correlation `int g(t x) h(t) dt` | `G(s) H(1 - s)` | 70 | `(alpha_g, beta_g) ∩ (1 - beta_h, 1 - alpha_h)` |
| product `g h` | `(1/(2*pi*i)) int G(w) H(s - w) dw` (Barnes-type integral) | 71 | **Minkowski sum** `(alpha_g + alpha_h, beta_g + beta_h)` |
| harmonic sum `sum lam_k g(mu_k x)` | `(sum lam_k mu_k**(-s)) G(s)` | 30, 338 | `(alpha, beta) ∩ Re s > sigma_a` (abscissa of the Dirichlet series) |
| Dirichlet-weighted `sum a_n g(n x)` | `A(s) G(s)` | 47 | `(alpha, beta) ∩ Re s > sigma_a` |

*Boundary terms* of the Euler/derivative rules vanish iff `x**s g(x) -> 0` at both ends, i.e. when `Re s` lies in the strip of `g` shifted by the order; the engine proves this from `alpha_x0`, `beta_xinf` (limits hand-off) and otherwise falls back to the **guaranteed strip**. The three **catalog consistency checks** that the rules obey (and that the build test of 18.4 runs): the Euler rule agrees with scaling by differentiation (`d/da M{g(a x)}|_(a=1) = -s G(s)`, which is the `M{x g'}` rule); the derivative rule is the Euler rule times the shift (`M{x g'} = -s G`, `M{g'}(s) = -(s - 1) G(s - 1)` for `n = 1`: `Gamma(s)/Gamma(s - 1) = s - 1`); the Hardy symbol is the integration rule composed with the weight `1/x`.

**Algorithm (deterministic normal form).** Identical in structure to TEC 7.3:

```
transform(node, conv):                                        # returns TecResult + MelRegionExt
    n <- canonicalize(node)                                   # merges nested power-affine wrappers: g(a1*(a2*x**p2)**p1) -> g((a1*a2**p1) * x**(p1*p2)); x**a*(x**b g) -> x**(a+b) g
    if table_hit(n):  return instantiate(hit, conv)           # rung 1, with convention conversion (7.2) and strip from the leaf
    for W in NORMAL_ORDER:                                    # sum, constant, reflection, argument power, scaling, power multiplication, log/Euler/derivative, integration, convolution/product, harmonic
        if outermost_wrapper(n) is W:
            children <- transform(child_i, conv) for each operand of W       # strictly smaller measure
            return compose(Phi_W, children)                   # includes strip algebra (7.7), space, type, flags
    if reflect_budget > 0 and reflection_hit(n):              # n is a symbol-side catalog shape (Laplace/Stieltjes/... multiplier): rung 16
            return reflect(reflection_hit(n)); reflect_budget <- reflect_budget - 1
    return Pass
```

**Termination and determinism.** As in TEC 7.3: let `d(n)` be the wrapper depth and `|n|` the node count; every non-reflection rule replaces a node by calls on strictly smaller operands in `(d, |n|)` lexicographic order (a power-affine wrapper loses one level after merging, a product splits into smaller operands), so the loop is finite with at most `|n|` rule applications; reflection is applied at most once per path and only onto a table hit, so `Pi = 2*d + reflect_budget` strictly decreases. **Confluence**: the wrappers generate the group of maps `x -> a*x**p` (acting on `s` by `s -> (s + shift)/p` with a positive scalar `a**(-s)` factor) together with multiplication by powers `x**a`; two applicable wrappers commute up to canonical form (`M{x**a g(x**p)}(s) = (1/abs(p)) G((s + a)/p)`, the unique composite); the engine fixes `NORMAL_ORDER` so the derivation and **trail are unique** and lane-independent.

*Worked chain* (Example B, 17.2): `x**2 * exp(-3*x)` is `power(2)( scaling(3)( e**(-x) ) )`: the table row `e**(-a*x)` with `a = 3` fuses the two inner wrappers (`3**(-s) Gamma(s)`), the outer `x**2` shifts: `3**(-(s + 2)) Gamma(s + 2)` with strip `Re s > -2` (shifted from `Re s > 0` by `-2`). Two rule applications, one table hit.

---

## 7.4 `[TEC]` Pair lookup by regex flat line (Mellin instantiation)

Forward: the canonical signal text (constants parameterised) is hashed (FNV-1a, 32 bit) and probed in the PHF; the leaf's `DomainGuard` and `MelStripExpr` are then evaluated with the bound constants; the leaf program is instantiated and **converted** (7.2). Inverse: the canonical symbol text plus the strip class is probed in the reverse index (6.9). When the key probe fails but the head belongs to the fusion-trigger set, the flat line of the node is run through the `flat-*`/`chain-*` shards (6.4). Rules:

- A leaf whose guard fails is **not** a hit: `(1 + x)**(-a)` with `Re a <= 0` has no strip (empty, `E16092`); `x**b/(1 + x)**a` with `Re(s + b)` outside `(0, Re a)` re-routes to continuation (7.8); `e**(-a*x**p)` with `Re a = 0` re-routes to the Abel/regularised rung (7.6).
- **Constants are parameters**: `a`, `b`, `p`, `nu`, `mu`, `lam`, `q` are bound by the matcher; a leaf with a *literal* (`e**(-x**2/2)`, `Ai(x)`, `1/sinh(x)`) matches that literal only.
- **Duplicates**: none among the 371 forward keys; reverse duplicates are resolved by strip (6.9).
- **Cost**: `O(1)` per probe, at most two probes (CHD), the shard run only on fusion-trigger nodes.

---

## 7.5 `[TEC]` Composite recognition and special-function parameter unification

```
recognise(S):                                                  # S: expression, returns a derivation or Pass
    terms <- split_sum(S)                                       # Linearity; each term is planned independently, in parallel
    for term in terms:
        c, core <- extract_constants(term)                      # Constant-class factors leave
        core <- merge_algebra(core)                             # x**a * x**b -> x**(a+b); exp(-a x)*exp(-b x) -> exp(-(a+b) x); (1+x)**p*(1+x)**q; H(1-x)*H(1-x) -> H(1-x)
        loop (measure-decreasing, <= peel_budget):              # peel wrappers in NORMAL_ORDER (7.3) until a core is reached
            if table_hit(core) or special_core(core): break     # Gamma / Beta / Gamma-quotient families (below)
            peel one wrapper; if none applies: Pass
        record chain
```

Recognition cases (each is a `RegexFusion` family of 6.4, verified structurally):

| Case | Recognised as | Result |
| :--- | :--- | :--- |
| `catalog_f(a*x**p)` | scaling + argument-power chain | `a**(-s/p) F(s/p)/abs(p)` (7.3), strip `p*(alpha, beta)` |
| `x**b * catalog_f` | power multiplication | `F(s + b)`, strip shifted |
| `ln(x)**n * catalog_f` | logarithm multiplication | `F^(n)(s)`: derivative by the GST in `s` (`Gamma'(s) = Gamma(s) psi(s)` for `e**(-x)`, leaf 207) |
| `g(x) * g(x)` (equality marker) | square | `merge_algebra` first (`e**(-x)**2 = e**(-2x)`, `(1 + x)**(-1)**2 = (1 + x)**(-2)`: **strip `(0, 2)` equals the Minkowski sum `(0,1) + (0,1)`**, a check); else Barnes integral (7.9) |
| `conv_m(g, h)` (equality marker for `g = h`) | convolution theorem | `G(s) H(s)` (`G(s)**2` for the marker) and, **if the product is a catalog symbol**, the convolution **has a closed form**: the engine *evaluates multiplicative convolution integrals by transforming* (Example C: `(1/(1 + x)) *_* (1/(1 + x)) = ln(x)/(x - 1)`) |
| `g(x) * h(x)` (no marker, both catalog) | product theorem | the **Mellin-side convolution table**: Gamma-weights `x**a e**(-x)` times `x**b e**(-x)` give `x**(a+b) e**(-2x)`; `e**(-x)*e**(-x)` gives `2**(-s) Gamma(s)` through the Barnes beta integral (leaf 360); else numeric (7.12) |
| `sum_n a_n f(n x)` | harmonic sum | `A(s) F(s)` (7.11) |
| `(1 + a*x**p)**(-c) * x**b` | Beta family | `(1/p) a**(-(s+b)/p) B((s+b)/p, c - (s+b)/p)`, strip `0 < Re(s + b) < p*Re(c)` |
| `exp(-a*x**p) * x**b` | Gamma family | `(1/p) a**(-(s+b)/p) Gamma((s+b)/p)`, strip `Re(s + b) > 0` |
| `H(1 - x) * x**a * (1 - x**p)**(c-1)` | truncated Beta | `(1/p) B((s+a)/p, c)`, strip `Re(s + a) > 0` |

### 7.5.1 Special-function unification onto the Fox H symbol

Bessel, Struve, Airy, hypergeometric, Mittag-Leffler, Meijer G and Fox H rows (`SPF`, 41 leaves) are **inverse Mellin transforms of Gamma quotients**. The engine keeps **one normal form** for the Mellin symbol side:

```
Sigma(s) = c * rho**(-s) * Prod_(j<=m) Gamma(b_j + B_j s) * Prod_(j<=n) Gamma(1 - a_j - A_j s)
                         / ( Prod_(j>m) Gamma(1 - b_j - B_j s) * Prod_(j>n) Gamma(a_j + A_j s) )        # Fox H; Meijer G: all A_j = B_j = 1
```

**Unification procedure** (`MstUnify`, deterministic; verified, never regex-decided): (1) rewrite each `Gamma(c + k*s)` factor with `k > 0` into the `b`-list, each `Gamma(c - k*s)` into the `a`-list (`a_j = 1 - c`), a `1/Gamma` into the denominator lists; (2) bring the `B_j`, `A_j` to a common rational form: by the **argument-power rule** `s -> s/p` with `p` the lcm of denominators, so the Fox H becomes a Meijer G of `x**p` (this is exactly how `K_nu(x)` becomes a Meijer function of `x**2/4`); the **Gauss multiplication theorem** splits/merges `Gamma(2 z) = pi**(-1/2) 2**(2z-1) Gamma(z) Gamma(z + 1/2)`; (3) cancel equal numerator/denominator factors (`Gamma(c + s)/Gamma(c + s)`, lowering `(p, q)`); (4) sort the parameter multisets and compute `(m, n, p, q)`; (5) the factor `rho**(-s)` becomes the **scaling** wrapper; the constant `c` the **linearity** wrapper. The canonical key `(p, q, m, n, sorted a, sorted b)` is looked up among the special-function leaves; non-matches fall to the general Mellin-Barnes rung (7.9), whose answer is itself a Meijer/Fox object (type `Function`, no closed form in elementary functions).

| Catalog function | Unified form (checked against the catalog rows) | Symbol | Strip (poles, then asymptotics) |
| :--- | :--- | :--- | :--- |
| `e**(-x)` | `G_(0,1)^(1,0)(x | 0)` | `Gamma(s)` | `Re s > 0` |
| `e**(-a*x**p)` | `H_(0,1)^(1,0)` with `B = 1/p`, scaling `a**(-s/p)` | `Gamma(s/p) a**(-s/p)/p` | `Re s > 0` |
| `(1 + x)**(-a)` | `Gamma(a)**(-1) G_(1,1)^(1,1)(x | 1 - a; 0)` | `Gamma(s) Gamma(a - s)/Gamma(a)` | `0 < Re s < Re a` |
| `K_nu(x)` | `(1/2) G_(0,2)^(2,0)(x**2/4 | nu/2, -nu/2)` | `2**(s-2) Gamma((s+nu)/2) Gamma((s-nu)/2)` | `Re s > abs(Re nu)` |
| `J_nu(x)` | `G_(0,2)^(1,0)(x**2/4 | nu/2, -nu/2)` | `2**(s-1) Gamma((s+nu)/2)/Gamma(1 + (nu - s)/2)` | `-Re nu < Re s < 3/2` (**conditional above `1/2`**, flag `abel`) |
| `1F1(a; b; -x)` | `(Gamma(b)/Gamma(a)) G_(1,2)^(1,1)(x | 1 - a; 0, 1 - b)` | `Gamma(b) Gamma(s) Gamma(a - s)/(Gamma(a) Gamma(b - s))` | `0 < Re s < Re a` |
| `2F1(a, b; c; -x)` | `(Gamma(c)/(Gamma(a) Gamma(b))) G_(2,2)^(1,2)(x | 1 - a, 1 - b; 0, 1 - c)` | `Gamma(c) Gamma(s) Gamma(a - s) Gamma(b - s)/(Gamma(a) Gamma(b) Gamma(c - s))` | `0 < Re s < min(Re a, Re b)` |
| `E_alpha(-x)` (Mittag-Leffler) | `H_(1,2)^(1,1)` with `A, B = alpha` (a genuine Fox H) | `Gamma(s) Gamma(1 - s)/Gamma(1 - alpha*s)` | `0 < Re s < 1` |
| `U(a, b, x)` | `G_(2,1)^(1,2)`-type | `Gamma(s) Gamma(a - s) Gamma(1 + s - b)/(Gamma(a) Gamma(1 + a - b))` | `max(0, Re b - 1) < Re s < Re a` |

*Checked*: the `K_0` row through the unified form: `M{K_0}(s) = (1/2)(1/2) 2**s Gamma(s/2)**2 = 2**(s-2) Gamma(s/2)**2` (power rule `p = 2` gives `1/2`, scaling by `1/4` gives `2**s`); at `s = 1.5` the integral `integral K_0(x) x**(0.5) dx = 1.0618241` (Simpson in `u = ln x`) and the formula `1.0618241` agree to `2.5e-8`; `K_0(1) = 0.42102444` is the quadrature value used. The **strip of a unified symbol** is `(max_j(-b_j/B_j), min_j((1 - a_j)/A_j))` over the **numerator** Gamma factors (the nearest pole of each family) intersected with the **asymptotic strip at `+inf`** (`beta_xinf`, from the limits engine: `J_nu` decays like `x**(-1/2)` oscillating, so the absolute strip ends at `1/2` and the conditional strip at `3/2`, catalog row 163: `strip convergence conditional`); the pole strip alone is necessary, not sufficient.

**Guards.** The unified symbol's parameters carry `DomainGuard`s: no `Gamma` argument at a non-positive integer on the contour; `a_j - b_h` not in `{1, 2, ...}` for `j <= n`, `h <= m` (the families must not pinch, 7.9); `Re` conditions of the leaf. A guard failure is `E16095`, never a continuation by plugging parameters.

---

## 7.6 `[TEC]` Distribution-valued transforms, homogeneous powers and Abel regularisation (Mellin instantiation)

**Result type.** `value_type` is `Function`, `Distribution` (atoms in `x` give entire symbols; homogeneous powers give distributions **on a line**), `Measure`, or `Series` (a harmonic sum with a pole lattice). The singular set of a Mellin result is the **pole table** (7.8); a `Distribution` result in the *symbol* variable is the line transform below.

**Atoms** (catalog rows and leaf 54): `delta(x - x_0) -> x_0**(s-1)` (entire); `delta^(k)(x - a) -> (-1)**k (s - 1)(s - 2)...(s - k) a**(s-1-k)` (entire, polynomial in `s`); any compactly supported distribution `u` on `(0, inf)`: `M{u}(s) = <u, x**(s-1)>`, **entire of exponential type** (leaf 366), `strip = Plane`, `x_lo`, `x_hi` recorded; `x**a*H(1 - x) -> 1/(s + a)`, `Re s > -Re a`; `x**a*H(x - 1) -> -1/(s + a)`, `Re s < -Re a`; `H(x - a) - H(x - b)` (indicator) `-> (b**s - a**s)/s`, entire.

**Homogeneous power (empty strip).** `f = x**a` has no fundamental strip (`alpha = -a`, `beta = -a`, empty). Its transform exists only **on the line** `Re s = -a` as a distribution in `t = Im s`: `M{x**a}(-a + i*t) = 2*pi*delta(t)` (the Mellin image of the Fourier pair `1 <-> 2*pi*delta`, 10.6), typed `Distribution`, space `Regularised`, `MstStripKind::Line`. Likewise `f = 1`, `f = e**x` (no strip at all: `E16092`, because the growth `e**x` is not even tempered in `ln x`, with a Laplace note) and `floor(x)` (leaf 267: not transformable; `floor(1/x)` is, `zeta(s)/s`, `Re s > 1`). The planner returns `E16092` for results whose type would be a function but whose strip is empty, and offers the line transform only under `wish = Both` with `allow_line = 1`.

**Abel / zeta regularisation.** Conditionally convergent oscillatory rows (`sin(x)`, `cos(x)`, `sin(x**2)`, `cos(x**2)`, `J_nu`, `Si`, `Ci`) have an **absolute** strip that is smaller (or empty) and a **conditional (Abel) strip**: `cos(x)` has `alpha = 0` and no absolute `beta` (the function does not decay), the catalog strip `0 < Re s < 1` is the Abel strip; `sin(x)`: absolute `(-1, 0)`, Abel `(-1, 1)`. The result carries `abel = 1`, space `Regularised`, and equals `lim_(eps -> 0+) M{f(x) e**(-eps*x)}`. *Checked*: `M{cos}(1/2) = Gamma(1/2) cos(pi/4) = sqrt(pi/2) = 1.2533141`; the damped integral with `eps = 1e-4` gives `1.253382`, which approaches the limit linearly in `eps` (difference `6.8e-5`). Abel results are `Float`-stamped only by the `Quadrature` stamp with the damping limit (never as `Tabulated` unless the row itself states the strip).

**Operation legality** (the rule that prevents invented answers):

| Operation | Defined when | Otherwise |
| :--- | :--- | :--- |
| `smooth * u` | smooth factor and `u` supported away from `0`, `inf`, or a power factor `x**a` (strip shift) | `E16092` for a factor that is not a power times a bounded smooth function |
| `delta(x - c) * phi(x)` | `phi` smooth at `c > 0`: `phi(c) delta(x - c)` | `E16092` if `phi` is singular at `c` |
| `u * v`, both singular | disjoint singular supports in `(0, inf)` | `E16092` |
| Mellin convolution `u *_* v` | one has compact support in `(0, inf)`, or both are supported in half-lines of the multiplicative group bounded on the same side, or both are transformable with a **common strip** | the generalised convolution only if the product of symbols is defined (then `M{u *_* v} = M{u} M{v}` is *used as the definition*) |
| pointwise evaluation of a `Line` result | never | `E16095`: only pairing with a test function in `t` |
| sum | always; **strips must intersect** (otherwise `Formal` only under `allow_formal`) | — |

**Test-function pairing** (the distribution stamp): for atoms, `<M u, phi> = <u, M^T phi>` with `M^T phi(x) = integral phi(t) x**(c + i t - 1) dt` for a deterministic family of Gaussian-in-`t` test functions `phi_k(t) = e**(-sigma_k t**2)` (`sigma_k` from the seed) and one **odd** probe `t e**(-t**2/2)`.

---

## 7.7 `[TEC]` Region and convergence tracking: spaces, strips, decay (Mellin instantiation)

**Fundamental strip from the growth of `f`** (leaves 36-39). The engine asks the limits engine for the leading exponents of `f` at the two ends (10.5): `f(x) = O(x**(-alpha - eps))` as `x -> 0+` and `O(x**(-beta + eps))` as `x -> +inf`; then `alpha < Re s < beta` (leaf 36). The strip is **empty** when `alpha >= beta` (`f = 1`: `alpha = beta = 0`; `f = e**x`: `beta = -inf`). A two-sided power `c`-behaviour at `0` and `d`-behaviour at `inf` has strip `-c < Re s < d` with poles at the two ends having residues `c_0` and `-c_inf` (leaf 39, catalog row `x**c` for `x < 1`, `x**(-d)` for `x > 1`: `1/(s + c) + 1/(d - s)`).

**The lattice of spaces** (`TecSpace` reading of 3.3). Propagation through the wrappers:

| Input space | Transform lands in | Facts recorded |
| :--- | :--- | :--- |
| `L1` (absolute convergence on the strip) | analytic in the open strip, `F(sigma + i t) -> 0` as `abs(t) -> inf` (Riemann-Lebesgue, leaf 37), `abs(F(sigma + i t)) <= integral x**(sigma-1) abs(f) dx` | strip from the growth exponents |
| `L2` with weight `x**(2c-1)` | `L2` on the line `Re s = c` (Mellin-Plancherel, leaf 42) | Plancherel stamp available at `c`; the unitary line for `L2(dx)` is `c = 1/2` |
| compactly supported distribution in `(0, inf)` | entire function of exponential type (leaf 366) | `strip = Plane`, support hull recorded |
| supported in `(0, 1]` (resp. `[1, inf)`) | analytic in a right (left) half-plane (Hardy-space statement for `L2`, leaf 362) | `RightHalf` / `LeftHalf` |
| `Regularised` (Abel, zeta) | defined only as a limit | `abel = 1` |
| `Measure` (atoms, positive measure) | entire if compactly supported; positive-definite on the multiplicative group iff the measure is positive | check for `Moment` requests |

**Analytic sector and vertical decay** (leaves 349-350). If `f` is analytic in the sector `abs(arg x) < theta` with `abs(f) = O(abs(x)**(-c))` uniformly, then `abs(F(c + i t)) = O(e**(-theta abs(t)))`; conversely exponential decay along vertical lines extends `f` analytically to the sector (Paley-Wiener-Mellin). The engine records `sector_theta` and `vert_decay`; they decide convergence of the **inversion integral** (absolute convergence along the line needs `F(c + i t) in L1(dt)`) and the choice of numeric contour (7.12). *Checked*: `Gamma(1/2 + i t)` decays as `sqrt(2 pi) e**(-pi*abs(t)/2)` (`e**(-x)` is analytic and decaying in `abs(arg x) < pi/2`; at `t = 5` the modulus is `9.73081e-4` against `sqrt(2*pi) e**(-5*pi/2) = 9.73081e-4`), while `pi/sin(pi*(1/2 + i t))` decays as `2*pi e**(-pi*abs(t))` (`1/(1 + x)` is analytic in the cut plane, `theta = pi`; at `t = 5`: `9.46887e-7` for both).

**Property conditions and sums.** Each rule of 7.3 has its strip condition, and the engine **checks the sum's strip, not just the parts'**: terms whose strips are disjoint (`e**(-x)` on `Re s > 0` plus `1/(e**x - 1)`-type terms on `Re s > 1` intersect in `Re s > 1`, but `x**a H(1 - x)` on `Re s > -a` plus `x**b H(x - 1)` on `Re s < -b` intersect only when `-a < -b`) are **not combined into one symbol** unless the intersection is non-empty; with an empty intersection the sum has no Mellin transform in any strip (`E16092`; `Formal` only under `allow_formal`, with each term's own strip recorded). A guaranteed strip (derivative rule) is replaced by the maximal strip whenever a table row for the *result* function exists (e.g. `M{(e**(-x))'} = -Gamma(s)` is valid on `Re s > 0`, though the rule only guarantees `Re s > 1`). If no strip is proven, the request is `E16092`; a strip proof that needs a peer fact (growth exponent) that the peer cannot supply downgrades the space to `Unknown` and, in `strict` mode, raises `E16095`.

---

## 7.8 Analytic continuation beyond the strip and pole bookkeeping

A Mellin symbol `F(s)` is, outside its strip, **only a meromorphic function**; whether it still "is the Mellin transform of `f`" depends on what is subtracted. The catalog's rules (leaves 73-75, 29, 76) are made algorithmic.

**Result typing.** Every symbol result is `StripValid` (equals the defining integral at every point of its strip) or `Continued` (a meromorphic continuation, with `MelRegionExt.poles` holding the poles **crossed** between the original strip and the continuation strip, each tagged `side = 0` (left, from the expansion at `0+`) or `side = 1` (right, from the expansion at `+inf`)). The **continuation strip** `(alpha', beta')` is the maximal pole-free vertical strip adjacent to the original one in the requested direction.

**Subtraction rule** (leaf 73, 74, 75): if `f(x) ~ sum_k c_k x**(a_k) (ln x)**(m_k)` as `x -> 0+`, then `F` continues meromorphically to `Re s > -a_N` with poles at `s = -a_k` (order `m_k + 1`) and principal parts determined by `c_k`; the continued function on a strip between two consecutive poles is the **exact Mellin transform of `f` minus the leading terms**,
```
F_cont(s) = M{ f(x) - sum_(k <= K) c_k x**(a_k) (ln x)**(m_k) H(1 - x) }(s)  +  sum_(k <= K) (principal part of c_k term at s = -a_k)
```
(and symmetrically at `+inf`: a pole at `s = b_k` with residue `-d_k` subtracts `d_k x**(-b_k)`).
*Checked* (all three by direct Bromwich line integrals at `x = 0.7`): `Gamma(s)` inverted on `Re s = 1/2` gives `e**(-x) = 0.4965853`; on `Re s = -1/2` (the pole `s = 0` crossed, residue 1) gives `e**(-x) - 1 = -0.5034147`; on `Re s = -3/2` (poles `s = 0, -1` crossed) gives `e**(-x) - 1 + x = 0.1965853`; matching the catalog rows `1 - e**(-x)` (`-Gamma(s)`, `-1 < Re s < 0`) and `e**(-x) - 1 + x` (`Gamma(s)`, `-2 < Re s < -1`). Rightward, `pi/sin(pi*s)` (`1/(1 + x)`, strip `(0, 1)`) has the pole `s = 1` with residue `-1`, so on `Re s = 3/2` it inverts to `1/(1 + x) - 1/x`; at `x = 2` the line integral gives `-0.1666667 = 1/3 - 1/2`.

**Algorithm.** (1) obtain the **pole table** of the symbol (from the unified Gamma-quotient normal form of 7.5.1 *exactly*: the left family poles `s = -(b_j + k)/B_j` and the right family poles `s = (1 - a_j + k)/A_j`, with orders from coincidences, residues from the closed Gamma residues `(-1)**k/k!`; for non-Gamma symbols from the **expansion of `f`** supplied by the series/limits engines, 10.4-10.5); lattice families are stored as **one record** (`lattice = 1`) with the closed residue formula, so `cont_max_poles` counts records, not poles; (2) sort by `Re s`, locate the target point/line, collect the poles between; (3) build the continued result with the crossed poles and the **list of subtracted terms** `x**(a_k)(ln x)**(m_k)` (this list is what the inverse plan on the new strip needs, 7.10.2); (4) cap by `cont_max_poles` (default 64 records), beyond which `E16097`.

**Soundness rules.** A `Continued` result is **never** passed to a Plancherel/Parseval stamp as if it were the transform of the original `f` (the identity holds for the subtracted function on the new line); it is **never evaluated at a pole** (`E16095`; the regular (finite) part and the principal part are returned instead, the *finite-part value* of zeta-regularisation, leaves 351-355: `zeta(-1) = -1/12`); and it is **never continued across a non-meromorphic point** (a function with an essential singularity at `0`, such as `e**(-1/x)`, has `alpha = -inf` and a symbol `Gamma(-s)` that continues without left poles: `LeftHalf` strip, `Re s < 0`, row `e**(-1/x)`). Zeta-regularisation, Casimir sums and heat-kernel zeta functions are `Asymptotic` requests whose answer is the constant term of a continued symbol at a pole (`sum n e**(-n*eps) = 1/eps**2 - 1/12 + O(eps**2)`, leaf 355).

---

## 7.9 Mellin-Barnes contour integrals: pole families, indentation, closing

A **Barnes request** asks for `(1/(2*pi*i)) integral_L Phi(s) x**(-s) ds` with `Phi` a Gamma quotient (Meijer G, Fox H, `pFq`, Feynman-type propagator splits, leaves 28, 31, 321-336, 369-370), or for the converse (a Meijer/Fox function's Mellin transform, which is the unified symbol).

1. **Unify** `Phi` (7.5.1) and read `(m, n, p, q)`.
2. **Pole families**: the *left family* `P_L = { -(b_h + k)/B_h : h <= m, k >= 0 }` and the *right family* `P_R = { (1 - a_j + k)/A_j : j <= n, k >= 0 }`. The contour `L` must **separate** `P_L` (to its left) from `P_R` (to its right).
3. **Separability** (guard): `P_L` and `P_R` must be disjoint; for Meijer G the condition is `a_j - b_h not in {1, 2, ...}` for `j <= n`, `h <= m` (a **pinch** otherwise: `E16095`, the integral is not defined by this contour).
4. **Contour shape**: if `max_h(-b_h/B_h) < min_j((1 - a_j)/A_j)` a **vertical line** `Re s = c` with `c` between works (default: the midpoint of the gap, or a point chosen for decay); otherwise the contour is an **indented/loop path** that threads the families: planned as `ResidueRequest` with contour kind 6 (`Barnes`, **PENDING CONVENTION**: a new code next to the IST's 0-5) and evaluated by residue sums (closing) or numerically along the path.
5. **Closing decision**: let `Delta = sum_(j <= q) B_j - sum_(j <= p) A_j` (`= q - p` for Meijer G). `Delta > 0`: closing **left** converges for every `x` (power series in `x**(b_h/B_h + k/B_h)`, Slater's theorem, leaves 336, 370); `Delta < 0`: closing **right** converges for every `x` (series in inverse powers); `Delta = 0`: left for `abs(x)` below the radius `R = Prod A_j**A_j / Prod B_j**B_j` (`R = 1` for Meijer G, with argument `(-1)**(p-m-n) x`) and right above it, with the arc decided by the growth of `Phi` (a limits hand-off on the Stirling exponent along the arcs). *Checked*: `2F1(1, 1; 2; -x) = ln(1 + x)/x` is `G_(2,2)^(1,2)`: at `x = 0.5` the left series `sum (-1/2)**k/(k + 1)` gives `0.8109302`, equal to `ln(1.5)/0.5`; the Cahen-Mellin line integral `e**(-x) = (1/(2*pi*i)) integral Gamma(s) x**(-s) ds` at `x = 0.7`, `c = 1/2` gives `0.49658530` (the left residues `(-1)**n x**n/n!`).
6. **Convergence region** for a **line** contour: absolutely convergent for `abs(arg x) < (m + n - (p + q)/2) pi` (leaf 334); on the boundary only conditionally (Abel flag). The Meijer G convolution rule (leaf 335) is **closed under multiplicative convolution**: `(p, q, m, n)` add, so the product theorem of 7.3 stays inside the Meijer class.
7. **Residue hand-off**: poles, orders and residues (with `ln x` terms for multiple poles) come from the residue engine ([`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md)); sums of the resulting `pFq` series from the series engine. For **Gamma-only** symbols the MST computes residues itself (closed Gamma residues) and uses the residue engine as an independent **second route** for the stamp.
8. **Barnes lemmas as identities**: the first lemma (leaf 323) and second lemma (324), the beta integral (360), are *table identities* used (a) to evaluate a Barnes integral that matches their shape without any contour work, (b) as verification oracles for the product theorem. *Checked*: first lemma with `a = b = c = d = 1/2` on `Re s = 0`: `(1/(2*pi)) integral (pi/cosh(pi t))**2 dt = 1.0000000` = `Gamma(1)**4/Gamma(2)`; with `(a, b, c, d) = (0.3, 0.5, 0.7, 0.9)` the contour value `0.602167028` equals `Gamma(1.0) Gamma(1.2) Gamma(1.2) Gamma(1.4)/Gamma(2.4)` evaluated by the formula to `7e-15`. **Indentation check**: with `a = -0.3` the pole `s = 0.3` of `Gamma(a + s)` lies to the right of `Re s = 0`; the line `Re s = 0.5` (between `0.3` and `0.7`) separates the families and gives `2.88928349 =` formula, whereas the unseparated line `Re s = 0` gives `-0.95647694`, a difference of exactly the residue `Gamma(b - a) Gamma(c + a) Gamma(d + a) = 3.84576043` (a pole crossed): the straight line is *wrong* unless the contour is moved to separate.

---

## 7.10 Asymptotics by residues, and the inversion ladder

### 7.10.1 Asymptotic evaluation of integrals by the poles of the Mellin transform (`Asymptotic` requests)

A request `asymptotic(f, x, at = 0 | inf, order = K)` (or an integral that the IST reduces to a Mellin convolution) asks for the first `K` terms of the expansion of `f`. Procedure (**direct mapping theorem** leaf 339, **converse mapping theorem** leaf 340, dictionary leaves 29, 76):

1. Obtain `F = M{f}` and its strip (rungs 1-10); for a *Mellin convolution* integral `integral f(t) g(x/t) dt/t` the symbol is `F G` and the expansion is that of the product.
2. **Pole table** to the left of the strip for `x -> 0+` (to the right for `x -> +inf`): from 7.8.
3. **Terms**: a pole of order `m + 1` at `s_0` with principal part `c (s - s_0)**(-m-1) + ...` contributes `(-1)**m c x**(-s_0) (ln x)**m / m!` at `0+` (leaf 76), and the negative of that at `+inf`; the expansion is `f(x) ~ -sum_poles Res( F(s) x**(-s) )` with the sign of the closing direction (leaves 337, 340). Higher-order poles (`Gamma(s)/(1 - 2**(-s))` at `s = 0`, a double pole) produce `ln x` factors; **lattice** poles produce **log-periodic** terms (`x**(-s_0) e**(-2*pi*i*k*ln x/ln 2)`).
4. **Order tracking**: the result carries the expansion `[(exponent a_k, log power m_k, coefficient)]` in increasing order and the **remainder exponent** `-c`: `O(x**(-c))` for a contour `Re s = c` placed to the left of all kept poles, valid **if** `F(s) = O(abs(s)**(-r))`, `r > 1`, along vertical lines of the shifted strip (the converse mapping condition; decay from `vert_decay` or a limits hand-off on `F`). If the condition is not provable the expansion is typed `Formal` (asymptotic series without a remainder claim) and the stamp is a numeric comparison.
5. **Hand-offs**: the **limits engine** supplies growth exponents and the decay order of `F` along vertical lines (Stirling); the **series engine** supplies Laurent coefficients of non-Gamma symbols at each pole and sums the resulting series (e.g. `zeta(-n)` values, Bernoulli numbers); the **solve engine** supplies zeros of denominators for rational symbols.
6. **Stamp**: compare the truncated expansion with `f` at deterministic sample points `x_j` where the next term bounds the error (`Quadrature`), and compare residues with the **independent** pole table (second route).

*Checked*: `sum e**(-n x) = 1/(e**x - 1)` has symbol `Gamma(s) zeta(s)` with poles at `s = 1` (residue `1`) and `s = -n` (residue `(-1)**n zeta(-n)/n!`), so `1/x - 1/2 + x/12 - x**3/720 + ...` (leaf 341); at `x = 0.1`: exact `9.508331945`, three terms `9.508331944`, difference `3.306e-10` against the next term `x**5/30240 = 3.307e-10` (the remainder is the next pole to within `1e-13`). The theta sum `sum e**(-n**2 x) ~ (1/2) sqrt(pi/x) - 1/2` (symbol `Gamma(s) zeta(2 s)`, poles `s = 1/2` and `s = 0`, all further `zeta(-2k) = 0`): at `x = 0.05`, `3.463327298` both (difference `< 1e-15`, remainder `O(e**(-pi**2/x))`). The **digital sum** `sum_(k >= 0) e**(-2**k x)` (symbol `Gamma(s)/(1 - 2**(-s))`: a double pole at `s = 0` and the **lattice** `s = 2*pi*i*m/ln 2`): at `x = 2**(-10)` the poles `s = 0, -1, -2, -3` give `log2(1/x) + 1/2 - gamma_E/ln 2 + x - x**2/6 + x**3/42 = 9.66823023`, the sum is `9.66822902`, and the difference `-1.2e-6` is within the log-periodic amplitude `2 abs(Gamma(2*pi*i/ln 2))/ln 2 = 1.573e-6` of the first lattice pair (the pole count and the periodic bound both come from the table).

### 7.10.2 The inversion ladder

`imellin(F, s, x, c)`: the request supplies a line `c` or lets the planner choose one (6.9). Methods (`MstInvMethod`), tried in this order:

| # | Method | Applies when | Output / conditions |
| :-: | :--- | :--- | :--- |
| 1 | **Table** (reverse key + strip, 6.9) | the symbol (with the line's strip) matches a row | `Tabulated`; the line must lie in the leaf's strip |
| 2 | **Mirrored wrappers** | `F(s + a)`, `a**(-s) F`, `F(s/p)`, `F(-s)`, `s*F`, `F/(1 - s)`, `F G`, `F'` ... | the **same wrapper table read backwards** (inverse of power multiplication is `x**(-a)` times the inverse of `G`, etc.); strips by the inverse images |
| 3 | **Rational symbols** (`Rational`) | `F = P(s)/Q(s)` proper, partial fractions by the PF engine | simple pole `A/(s + a)` with the pole **left** of the line: `A x**a H(1 - x)`; **right** of the line: `-A x**a H(x - 1)`; order `m + 1`: factor `(ln(1/x))**m/m!` (leaf 77); polynomial part: `delta^(k)(x - 1)` (distribution) |
| 4 | **Residue sum** (`ResidueLeft/Right`) | meromorphic `F` with decay on arcs | closing left gives the expansion at `0+` (positive powers), right at `+inf`; poles from 7.8; the **continued strips** give the function minus the crossed terms (7.8) |
| 5 | **Barnes / Meijer** | Gamma quotient | unify (7.5.1), evaluate (7.9); result a Meijer G / Fox H (function class, possibly reducible to a catalog row) |
| 6 | **Contour numeric** (`ContourNumeric`) | none above applies | line integral `x**(-c)/(2*pi) integral F(c + i t) e**(-i t ln x) dt` truncated at `T` from the decay data, by the functional-approximation tree (10.7), oscillatory kernel `e**(-i t ln x)` (Filon-type) |
| 7 | **Log-grid** (`LogGrid`) | many `x` on a geometric grid | inverse FFT of `F(c + i w_m)` (7.12) |
| 8 | **Saddle** (`Saddle`) | large-parameter inversion (e.g. `Gamma(s) x**(-s)` for large `x`, leaf 358) | steepest descent via limits/series; stamp `Quadrature` |

*Checked (rational symbols and the payoffs of Black-Scholes, leaves 295-298)*: `F(s) = 1/(s*(s + 1))` has the poles `0` and `-1`. Partial fractions `1/s - 1/(s + 1)`. On `Re s = 1` (both poles left) the inverse is `H(1 - x) - x H(1 - x) = (1 - x)**+` (put payoff, `K = 1`); on `Re s = -2` (both right) `-H(x - 1) + x H(x - 1) = (x - 1)**+` (call payoff); on `Re s = -1/2` (pole `-1` left, `0` right) `-x H(1 - x) - H(x - 1) = -min(x, 1)`. Direct Bromwich integrals: `c = 1`: `0.50000003` at `x = 1/2` and `7e-9` at `x = 2`; `c = -2`: `4e-9` at `x = 1/2`, `1.0000001` at `x = 2`; `c = -1/2`: `-0.49999999` at `x = 1/2`, `-1.0000000` at `x = 2` (tail truncation of the `1/t**2` integrand at `T = 3000` explains the `1e-8` residuals). The **same symbol, three lines, three different functions**: the planner never answers a rational-symbol inverse without a line.

**Choice of the line.** (a) the request's `c` if given; (b) otherwise the center of the **leftmost** strip containing an admissible line (the strip adjacent to the origin of the catalog row); (c) `strict` mode raises `E16095` when several strips exist. The chosen line and the **list of crossed poles** (for a continued strip) are recorded in the trail so the stamp can reproduce the choice.

---

## 7.11 Harmonic sums, Dirichlet series, Perron-type summatory functions

**Harmonic-sum rung** (`Harmonic`). A node `sum_k lam_k f(mu_k x)` (frequencies `mu_k > 0` increasing, weights `lam_k`) has symbol `(sum_k lam_k mu_k**(-s)) F(s)` (leaves 30, 338); for `mu_k = k` it is the **Dirichlet series** `A(s) F(s)` of the weights (leaf 47). The planner: (1) split into the **base function** `f` (rung 1) and the **Dirichlet series** `A(s)`; (2) identify `A(s)` from the coefficient sequence by the **sequences/series engines** (multiplicative functions, Euler products leaf 241, Dirichlet convolution `A B` leaf 242): the table of rows 247-268 gives `zeta(s)`, `1/zeta(s)`, `zeta(s - 1)/zeta(s)`, `zeta(s) zeta(s - k)`, `zeta(s)**2`, `-zeta'(s)/zeta(s)`, `zeta(2s)/zeta(s)`, `zeta(s)/zeta(2s)`, `zeta(s)**2/zeta(2s)`, `eta(s)`, `zeta(2s)`, `L(s, chi)` (`beta(s)` for `chi_4`), Lerch `Phi(z, s, a)`, Hurwitz `zeta(s, a)`; (3) **abscissa** `sigma_a` of `A` (Euler product / coefficient growth, from the series engine) is **intersected into the strip**: `Gamma(s) zeta(s)` is valid on `Re s > 1`, not on `Re s > 0`; (4) **geometric (q-)sums** `sum_k f(q**k x)` give `F(s)/(1 - q**s)` with the **log-periodic pole lattice** at `s = 2*pi*i*m/ln(1/q)` (row 202, leaf 344): typed `Series`, `lattice = 1`.

**Counting functions and Perron.** `sum_(n <= 1/x) a_n = sum_n a_n H(1 - n x)` has symbol `A(s)/s`, `Re s > sigma_a` (rows 263-264); `floor(1/x)` is `zeta(s)/s` and `{1/x}` is `-zeta(s)/s` on `0 < Re s < 1` (rows 263, 265). A `Perron` request `sum_(n <= x) a_n = (1/(2*pi*i)) integral_(c - i*inf)^(c + i*inf) A(s) x**s/s ds` (`c > sigma_a`, half the last term at integers, leaf 231) is planned as an `Asymptotic` request on `A(s) x**s/s`: residues at the poles of `A` give the main terms (`zeta(s)**2` at `s = 1`: double pole giving `x ln x + (2*gamma_E - 1) x`; `zeta(s - 1)/zeta(s)` at `s = 2`: `3 x**2/pi**2`), and the **zeros of `zeta`** give the oscillating terms (`psi(x) = x - sum_rho x**rho/rho - ...`, leaf 235) as `Formal` pole sums (infinite lattice with no closed form: the engine states the main term and the remainder exponent, never a closed form for the error). *Checked*: `sum_(n <= 1000) phi(n) = 304192` against `3 N**2/pi**2 = 303963.55` (difference `228` within the stated `O(N ln N)`); `sum_(n <= 10000) d(n) = 93668` against `N ln N + (2*gamma_E - 1) N = 93647.72` (difference `20.28`, the catalog's remainder `O(x**(1/3))` with `N**(1/3) = 21.54`). Tauberian statements (leaves 229-230, Wiener-Ikehara) give a **regularity** guard: a simple rightmost pole at `s = alpha + 1` means regular variation of the tail.

**`ExactConst` values.** Rows 188-196 (Stefan-Boltzmann, photon number, Bose/Fermi integrals, specific-heat integral) are `Gamma(s) zeta(s)`-type values at rational `s`: results carry the closed form (`pi**4/15`, `2 zeta(3)`, `(sqrt(pi)/2) zeta(3/2)`, `7 pi**4/120`) with `ExactConst`. *Checked*: `integral x**3/(e**x - 1) dx = 6.493939402` by quadrature against `Gamma(4) zeta(4) = pi**4/15 = 6.493939402`.

---

## 7.12 The logarithmic-grid numerical Mellin transform (the discrete analogue)

**Definition** (leaves 218-221, 45-46). With `x = e**u`: `F(c + i w) = integral g(u) e**(i w u) du`, `g(u) = f(e**u) e**(c u)`. Sample at `x_k = x_0 e**(k h)`, `k = 0..N-1` (`u_k = u_0 + k h`), apply the trapezoid rule and an FFT in `k`: `F(c + i w_m) ~ h e**(i w_m u_0) sum_k g(u_k) e**(2*pi*i m k/N)`, `w_m = 2*pi*m/(N h)` (cost `O(N log N)`). The **inverse** is `f(x_k) = (x_k**(-c)/(2*pi)) integral F(c + i w) e**(-i w u_k) dw` by an inverse FFT of `F(c + i w_m)` on a uniform `w`-grid (leaf 220); **Mellin convolution** is an ordinary convolution of log-grid samples (`dt/t -> dv`, leaf 221), by FFT in `O(N log N)`. The FFT kernel itself is the FST's (`FT_FFT_*` plans of [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) 7.8); the MST owns the **grid design and the conditions**.

**Conditions** (each checked at plan time; failure -> the next numeric method or `E16095`/`E16097`):

| # | Condition | Meaning | Stamp |
| :-: | :--- | :--- | :--- |
| C1 | the line `Re s = c` lies **inside the fundamental strip** | else the sum approximates a *different* function (the continued one) | strip proof (7.7) |
| C2 | **truncation**: `g(u)` negligible at `u_0` and `u_0 + (N-1) h` | decay of `f(x) x**c` at `x_0` and `x_0 e**((N-1)h)`; from `alpha_x0`, `beta_xinf` and `c`: need `c > -alpha` and `c < beta` with margins | `trunc_bound` |
| C3 | **aliasing**: the log-spectrum `F(c + i w)` negligible for `abs(w) > pi/h` | the error is exactly the Poisson images `sum_(m != 0) F(c + i (w + 2*pi*m/h))` e**(-2 pi i m u_0/h)` (below) | `alias_bound` |
| C4 | **analyticity** of `g` in a strip `abs(Im u) < a` around the real axis | geometric convergence in `h`: error `~ e**(-2*pi*a/h)`, with `a = sector_theta` of `f` (7.7) | `sector_theta` |
| C5 | **wrap-around**: the DFT is periodic in `u` with period `N h` | pad so that `N h` exceeds the support of `g` plus the range of `u` requested; Mellin convolution needs `N >= N_f + N_g - 1` | length check |
| C6 | oscillatory / conditional symbols (`abel = 1`: `J_nu`, `sin`) | slow decay of `F` on the line or of `f` at `inf`: **ringing**; use a damping or a larger `N`; result `err_is_rigorous = 0` | `Quadrature` against the Abel limit |

*Checked (C3, C4 with real numbers)*: `f = e**(-x)`, `c = 1`, `w = 0.7`, window `u in [-30, 4]`: the trapezoid sum against `Gamma(1 + 0.7i) = 0.67282539 - 0.20285244i` has errors `1.0e-3` (`h = 1`), `1.5e-5` (`0.7`), `6.4e-8` (`0.5`), `1.6e-11` (`0.35`), `6.7e-14` (`0.25`): **geometric in `1/h`** (`e**(-pi**2/h)` times a polynomial prefactor, because `e**(-x)` is analytic in the sector `theta = pi/2`, `a = pi/2`, so `2*pi*a = pi**2`). The aliasing sum predicts the error exactly: the images `abs(Gamma(1 + i(0.7 +- 2*pi/h)))` sum to `1.034e-3` at `h = 1` (observed `1.025e-3`) and `7.75e-8` at `h = 0.5` (observed `6.38e-8`); at `h = 0.25` the error `6.7e-14` equals the **left truncation** `e**(-30) = 9.4e-14` (condition C2), not aliasing. The planner chooses `h` from the target tolerance by `2*abs(F(c +- i pi/h))`-type tail estimates and `N h` from the truncation estimates.

**Scale invariance as a stamp** (leaf 222): `M{f(a x)}(c + i w) = a**(-c) e**(-i w ln a) F(c + i w)`: the modulus on `Re s = c` is `a**(-c)` times the original; on `c = 0` (when it converges) exactly invariant. The stamp verifies a log-grid result by transforming a **dilated copy** (a shift by `ln a` in `u`) and checking the modulus and phase relation: an error model that is independent of the data. FFTLog-type refinements beyond the catalog (**low-ringing offsets** that choose `x_0` or `c` to make the Gamma-ratio phase vanish at the grid Nyquist point) are **not** in the catalog and are listed as an open item (18.6); the planner chooses `c` as the strip center unless decay data indicate otherwise.

---

## 7.13 Multidimensional, Fourier-Mellin and radial transforms

- **`ContND`** (leaf 53): `F(s_1, ..., s_n) = integral_(R_+**n) prod x_j**(s_j - 1) f(x) dx`; the strip is a **tube** `{ s : alpha_j < Re s_j < beta_j }` (a product of strips, `MelStrip` per variable). Separable `f = prod f_j` is `prod F_j(s_j)` (parallel tasks, strips independent); products and ratios of independent positive variables (7.14) are the `n`-D convolution theorem. Non-separable signals: no closed form unless a table family (Dirichlet / Lauricella / Appell Mellin-Barnes, leaves 369, multiple Mellin-Barnes representations) matches; else numeric (7.12 per axis).
- **Radial functions in `R**n`** (leaf 367): `integral_(R**n) abs(x)**(s - n) f(abs(x)) dx = omega_n M{f}(s)` with `omega_n = 2*pi**(n/2)/Gamma(n/2)`; the plane (leaf 368): `integral_(R**2) abs(x)**(s - 2) f(x) dx = integral_0^(2*pi) M_r{f(r, theta)}(s) d(theta)`. Radial `n`-D **Fourier** transforms are Hankel transforms of order `n/2 - 1` (FST 7.12, Hankel hand-off); the Mellin relation to Hankel is leaf 51: `M{H_nu f}(s) = 2**(s-1) Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) M{f}(2 - s)`.
- **Fourier-Mellin** (leaves 52, 223-225): `FM_f(s, m) = integral_0^inf integral_0^(2*pi) f(r, theta) r**(s-1) e**(-i m theta) d(theta) dr`; scaling and rotation act as `a**(-s) e**(-i m alpha)`; the angular harmonics are a **Fourier-series hand-off** to the FST (`FourierSeries` kind) and the radial part a `Cont1D` request per `m`. The invariants `abs(FM(c + i w, m))` are scale/rotation descriptors (up to `a**(-c)`); the stamp is the dilation/rotation check of 7.12. Image registration (leaf 224, phase correlation of log-polar magnitudes) is a pipeline (`$ppl`) recognised only as a composition of these requests.

---

## 7.14 Products of random variables, moment functions, Mellin-multiplier operators

**`Moment` requests** (rows 269-293, leaf 229): for a density `f_X` on `(0, inf)`, `M_X(s) = E[X**(s-1)] = integral x**(s-1) f_X dx`, **strip = the set where the moment exists** (`Gamma(k, theta)`: `Re s > 1 - k`; Pareto: `Re s < alpha + 1`; log-normal: entire; half-Cauchy: `0 < Re s < 2`). For independent positive `X`, `Y`: product `M_(XY)(s) = M_X(s) M_Y(s)` with density the **Mellin convolution**; ratio `M_(X/Y)(s) = M_X(s) M_Y(2 - s)` (strip `(alpha_X, beta_X) ∩ (2 - beta_Y, 2 - alpha_Y)`); power `M_(X**p)(s) = M_X(p (s - 1) + 1)`; products of `n` independent `U(0, 1)` variables have symbol `1/s**n`, density `(ln(1/z))**(n-1)/(n-1)!` (row 88: `(ln(1/x))**(a-1) H(1 - x) -> Gamma(a)/s**a` with `a = n`). Sums are **not** multiplicative (leaf 361): a `Moment` request for `X + Y` is routed to the Laplace / characteristic-function hand-off through `M{L f}(s) = Gamma(s) M{f}(1 - s)` (10.6), never to a product of symbols.

**Recovering a density** from a moment function is an inverse request on the **line inside the moment strip** (7.10.2); moment-determinacy caveats (log-normal: the entire symbol does *not* make the moments on the integer lattice determine the law, leaf 293) are why the **line** (not the integer moments) is the primary datum. The **tail exponent** of a density is the rightmost pole of `E[X**(s-1)]` (leaf 229); Zipf/power-law probability mass functions go through the Dirichlet-series symbol `zeta(a + w)/zeta(a)` (7.11).

*Checked*: the product `Z = X Y` of two independent `Exp(1)` variables has symbol `Gamma(s)**2` and density `2 K_0(2 sqrt(z))`; the first moment `E[Z] = M(2) = Gamma(2)**2 = 1` is reproduced by `integral z * 2 K_0(2 sqrt(z)) dz = 1.0000000` (Simpson in `u = ln z`, with `K_0` evaluated from `integral e**(-x cosh t) dt`); the ratio of two independent `Exp(1)` has density `1/(1 + z)**2` and symbol `Gamma(s) Gamma(2 - s)`, strip `(0, 2)`.

**`Operator` requests** (rows 313-319, rules 63, 67): a Mellin-multiplier operator is **diagonal**: symbol `m(s)` on its strip (Hardy `1/(1 - s)`, `Re s < 1`; dual Hardy `1/s`, `Re s > 0`; Cesaro `1/(1 - s)`; Stieltjes/Hilbert `pi/sin(pi*s)` with reflection; Riemann-Liouville `Gamma(1 - a - s)/Gamma(1 - s)` with a shift `s + a`; Erdelyi-Kober `Gamma(eta + 1 - s)/Gamma(eta + alpha + 1 - s)`; Weyl `Gamma(s)/Gamma(s + a)`). Composition is a product of symbols. By Mellin-Plancherel the **operator norm on `L**2(dx)`** is `sup_t abs(m(1/2 + i t))`: planned as a one-variable maximisation over `t` (the solve/limits engines): Hilbert `m = pi/sin(pi s)`: `abs(m(1/2 + i t)) = pi/cosh(pi t)`, maximum `pi` at `t = 0` (leaf 313); Hardy `abs(1/(1/2 - i t))` has maximum `2 = p/(p - 1)` at `p = 2` (leaf 314). The norm is a `Symbolic` result with the line named.

---

# 8. COMPOSITION, STRIPS, CONTINUATION & VERIFICATION

## 8.1 Result composition over the tree

| Combinator | Value / form | Convention | Type / space | **Strip** | Exactness |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `c * f` | `c * F` | same | same | same | same |
| `f + g`, `f - g` | `F +- G` | **converted to one** (the request's, 7.2) | type join (`Function` + `Distribution` = `Distribution`); space = the space proven for the **sum** (7.7) | **intersection** `(max alpha, min beta)`; empty -> `E16092` | weakest of the terms |
| scaling `f(a x)` | `a**(-s) F` | same | same | **unchanged** | same |
| power multiplication `x**a f` | `F(s + a)` | same | same | **shift** by `-Re a` | same |
| argument power `f(x**p)` | `F(s/p)/abs(p)` | same | same | `p > 0`: `(p alpha, p beta)`; `p < 0`: `(p beta, p alpha)`; **never** a centred-half-width `min` | same |
| reflection `f(1/x)` | `F(-s)` | same (or C) | same | `(-beta, -alpha)` | same |
| logarithm multiplication | `F^(n)` | same | same | unchanged | same |
| Euler / derivative / weighted derivative | 7.3 | same | space may drop to `Regularised` if boundary terms fail | Euler unchanged; derivative `(alpha + n, beta + n)` guaranteed | same |
| integration / Hardy | 7.3 | same | same | image intersected with the half-plane side condition | same |
| Mellin convolution `f *_* g` | `F G` | same | `L1 *_* L1 -> L1`; with `L2` weights, Plancherel line shared | **intersection** | `Symbolic` only if a closed row for `F G` exists |
| product `f g` | Barnes convolution of symbols | same | legality table 7.6 | **Minkowski sum** | `Symbolic` only if a closed Barnes/Gamma evaluation exists |
| correlation | `F(s) G(1 - s)` | same | same | `(alpha_f, beta_f) ∩ (1 - beta_g, 1 - alpha_g)` | same |
| harmonic / Dirichlet sum | `A(s) F(s)` | same | `Series` if a pole lattice; `Function` otherwise | intersected with `Re s > sigma_a` | `Symbolic` |
| continuation | `F_cont` | same | `Formal` as a symbol; the *subtracted* function is the `Function` | **new** strip between consecutive poles; `cont = Continued`, crossed poles recorded | `Symbolic` |
| inverse of a symbol on a line | table / rule / residue / Barnes / numeric (7.10.2) | same | `Function` almost everywhere; `Midpoint` flag at jumps (`x**a H(1 - x)` at `x = 1`: the Bromwich integral converges to the **midpoint** `(f(x+) + f(x-))/2`, leaf 40) | the line's strip; time/space support from the pole sides | same |
| asymptotic expansion | 7.10.1 | same | `Function` + remainder, or `Formal` | the strip and the continuation strip it used | `Symbolic` / `ExactConst` / `Float` |

## 8.2 Strips, poles, analyticity

Every result carries a **`TecRegion`** whose first interval is the strip `(alpha, beta)` (plus the parameter guards and `branch`), and a **`MelRegionExt`** with the pole table, growth exponents, sector and support hull. Sources of excluded points: poles of closed forms (`1/s`, `Gamma(s)` at `-n`, `1/sin(pi*s)`, `zeta(s)` at `1`), leaf `DomainGuard`s (`Re a > 0`), the **boundary of the strip** (the transform is analytic inside, singular or undefined on the boundary: `s = alpha`, `s = beta` are *not* in the region), and boundary values of Abel results. A request that **evaluates at an excluded point** (`Gamma(s)` at `s = 0`, a `Line` result pointwise) is not evaluated: the emitter returns the Laurent regular part and the principal part, or raises `E16095` in `strict` mode. Inverse results carry the **support** deduced from the pole sides (all poles left of the line: supported on `(0, 1]`-type truncations; all right: tails; mixed: two-sided) and the `Midpoint` flag at jumps (`x = 1` of the truncation rows).

## 8.3 Convention policy

| Policy | Meaning | Default for |
| :--- | :--- | :--- |
| `Requested` | the result is rewritten in the request's convention by 7.2 (no label left implicit) | all symbolic requests |
| `Native` | the result keeps the convention of the matched catalog row and records it | numeric requests where conversion is a pure affine map in `s` (`MstConfig.native_ok = 1`) |
| `Unitary` | convention D on the Plancherel line enforced for operator-norm statements (adjoints, energy, scale-invariance stamps) | adjoint plans (10.1), Parseval/Plancherel stamps, `Operator` norms (7.14) |

The catalog texts carry the strip in the result column; the engine **strips** it from the leaf program at instantiation and re-attaches the request's strip (after the wrapper algebra). A plan whose operands were converted records every conversion `(leaf, from, to)` in the trail; `E16094` when a conversion or a strip map is not defined.

## 8.4 `[TEC]` Verification stamps (soundness contract, Mellin instantiation)

**Contract:** a result leaves Stage E only with a stamp other than `Unverified` (TEC 8.4).

| Stamp | How it is earned (Mellin) | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with all guards and the **strip** satisfied, constants bound, convention converted by 7.2 | catalog trust (checked back by 18.4) |
| `RoundTrip` | the result is inverted **through a different route** than the one used to derive it (derived by table -> inverted by residue sum or the numeric contour; derived by wrappers -> inverted by the mirrored wrappers; never the same reverse-index entry) on a line **inside the strip**, at `n_points` deterministic `x_j`, and compared after canonicalisation (a.e.; `Midpoint` at jumps) | symbolic or numeric proof of invertibility on the strip |
| `Parseval` | `L2` results: `integral abs(f)**2 x**(2c-1) dx` versus `(1/(2*pi)) integral abs(F(c + i t))**2 dt` (both through the IST, or numeric); the general-line form `integral f g x**(c-1) dx = (1/(2*pi*i)) integral F(s) G(c - s) ds` (leaves 42-43, 11) for pairs | catches wrong scale factors; *checked*: `f = e**(-x)`, `c = 1/2`: `0.5 = 0.5` (`5e-14`) |
| `Pairing` | atoms and line transforms: `<M u, phi> = <u, M^T phi>` for a deterministic test-function family including an odd probe (7.6) | the stamp for `Distribution` results |
| `Quadrature` | the defining integral **at `n_points` points `s_j` in the open strip**, by an independent quadrature in `u = ln x` (G7-K15, Filon for oscillatory kernels) at the same tolerance; for `Continued` results the stamp integrates the **subtracted function** at points inside the *new* strip | value correct to `err_bound` |
| `Symmetry` | reality `F(conj s) = conj F(s)` for real `f`; positivity (`F(sigma) > 0` for `f >= 0` on the real axis, convexity in `sigma` of `ln F` for positive `f`); strip consistency (compact support implies entire; `L2` support in `(0, 1]` implies right half-plane Hardy behaviour); **sector/decay consistency** (`theta` versus measured `vert_decay`); poles of a continued symbol versus the asymptotic expansion of `f` (a second, independent derivation) | cheap necessary condition; **never sufficient alone** |
| `ProvenNone` | `E16092` case with the cited reason (empty strip, growth `e**x`, `floor(x)`, undefined product) | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

**Mellin-specific rules.** (i) **Sample points lie strictly inside the strip** (never on the boundary; for half-planes at distance `>= 1/2` from the finite edge or at `c = alpha + 1`, deterministic by seed) and away from poles. (ii) A `Continued` result is stamped against the **function it actually transforms** (original minus subtracted terms); the stamp trail records the subtracted terms. (iii) **Forward/inverse consistency checks** (the round-trip contract of the single tree): `M^(-1) M f = f` (a.e.; midpoint at jumps) on a line in the strip; `M M^(-1) F = F` on that line; **idempotent conversion** `A -> B -> A` returns the original symbol and strip; **reflection involution** `x -> 1/x` twice is the identity; **Mellin-Parseval** with the registry constants; **Plancherel unitarity** `norm(M f) = sqrt(2*pi) norm(f)` (so `M_D` of 7.2 is isometric); **mirror integrity** is vacuous (no mirror chapter) but **strip-key uniqueness** (6.9) is checked at build time: every reverse-key group must have disjoint strips or equal results; **catalog rules against rows**: each operational rule of 7.3 is tested on at least one row (the 15 worked rows of P03.C06 are exactly such tests, leaves 203-217). A **stamp failure** discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16093` (never in a wrong answer).

## 8.5 Branch-, sign- and domain-sensitive identities

Identities valid only on a branch, a strip or a parameter range are **guarded rewrites**: `a**(-s)` for complex `a` with `Re a > 0` uses the principal branch of `ln a` (guard `Re a > 0`, `branch = 1`; `e**(-a x**p)` with `Re a = 0` is an Abel row, not a table hit); the real-variable domain `x > 0` makes `x**(-s) = e**(-s ln x)` unambiguous (no branch of `x**s` appears, unlike the Fourier chirp rows); the reflection `Gamma(s) Gamma(1 - s) = pi/sin(pi*s)` holds everywhere, but `Gamma(s - 1) sin(pi*(s - 1)/2)` and `-Gamma(s - 1) cos(pi*s/2)` (the two catalog spellings of `M{sin(x)/x}`) are the *same function*, compared as meromorphic functions, not as text; `zeta(2s)` versus `zeta(s)` rows are distinct heads; `H(0)` and the value of `x**a H(1 - x)` at `x = 1` are almost-everywhere conventions with the **Bromwich midpoint** `1/2`; `ln abs(1 - x)` carries an integrable singularity at `x = 1` (a hole of measure zero); `floor(1/x)` has a *dense* set of jumps at `x = 1/n` and its inverse is a pointwise-midpoint statement only. Two different closed forms of a symbol (`Gamma(s - 1) sin(pi(s - 1)/2)` versus `-Gamma(s - 1) cos(pi s/2)`) are **equivalent results** when the quadrature stamp holds at the sampled strip points; the verify step compares as meromorphic functions (pole tables and sampled values), not as text.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Memoized transform DAG**: results are cached by hash-cons id of `(signal, variable, convention, line, space request, wish, tol)` in `MstMemoCache` (L0 per-lane / L1 shared sharded); a repeated sub-transform reached from two parents is planned once. One symbol is shared by `M{f}`, `M{x f'} = -s F`, `M{ln(x) f} = F'`, `M{f(a x)} = a**(-s) F` requests on the same `f`.
- **One Gamma-quotient evaluator** (`MT_SPEC`, 12.5): every `SPF`, `DIR` and probability row reduces to the same normal form (7.5.1), so a single log-Gamma / Stirling kernel with shared coefficient tables serves all rows; parameter vectors are batched along `s` (a vertical-line contour evaluation of 400 nodes is one call).
- **Log-grid plan cache ("wisdom")** keyed by `(N, h, u_0, c, kind)`; plan choice uses the **cost model only** so that cold and warm builds are byte-identical; twiddle tables are shared with the FST plans of the same `N`.
- **Hoisting** of loop-invariant requests (4.4); **batching** of loop-variant transforms over a parameter vector (the same strip shape across members of a parametric family is proven once).
- **Strip elimination**: a symbol whose strip proof is shared by a loop family (`e**(-k*x**2)` for all `k > 0`) is proven once with `k` symbolic.
- **Pole-table reuse**: `Asymptotic`, `Continuation` and `Barnes` requests on the same symbol share one pole table (the table is a plan-level object, hash-consed).
- **Dead transform elimination**: a result unused, or one whose strip proves emptiness (e.g. `e**x` forward), is removed with its `E16092` recorded.

## 9.2 Cost model and method dispatch

The planner estimates, per rung, `cost(r) = c_match(r) + P_pass(r) * (cost of the rest) + c_verify(r)`; the order of 7.1 is the default because `c_match` grows along it. Dispatch decisions that matter:

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| exact table hit, any wish | `Table` | `O(1)`, stamped `Tabulated` |
| symbolic or `Both` wish | full ladder | closed form + strip required |
| `Numeric` wish, closed form available and cheap | evaluate the closed form | one Gamma-quotient evaluation (`c_F`) per `s` |
| inverse at **few** `x`, symbol cheap, smooth decay | direct **contour quadrature** (7.10.2 rung 6) | cost `K * M * (c_F + 12)` for `K` points and `M` nodes |
| inverse at **many** `x` on a geometric grid | **log-grid** (7.12) | one FFT amortises `O(N log N)` over `N` points |
| inverse, `x` small (`< 1`) and left poles simple, Gamma decay | residue sum (closing left) | geometric/factorial convergence, `T` terms |
| inverse, `x` large and right poles | residue sum (closing right) or asymptotic expansion | same |
| rational symbol | partial fractions (rung 13) | closed form, truncation rows |
| asymptotics requested | `Asymptotic` rung | pole table is a by-product of 7.5.1 |
| `E16092` proved | no search of the proved-negative space | negative stamp |

*Computed (model units, TEC 9.4, `c_F = 200` real flops for one Gamma-quotient evaluation)*: direct contour quadrature with `M = 400` nodes costs `400 * (200 + 12) = 84 800` per output point; the log-grid plan with `N = 1024` costs `N * c_F` (symbol on the `w`-grid) `= 204 800`, plus the FFT `5 N log2 N = 51 200` (FST 7.8, radix-2), plus `6 N = 6 144` (phase and `x_k**(-c)` scaling): `262 144` in total. **Break-even at `K = ceil(262 144 / 84 800) = 4` output points**; for `K = 1024` the grid is `262 144 / (1024 * 84 800) = 3.0e-3` of the cost of repeated contours (`about 330` times cheaper). The constants are design targets.

**Default budgets** (*target*, not measurements): ladder budget 256 rung applications and 5 ms planning wall time per request; `peel_budget` 16 wrappers per signal; `n_points` 16; `tol_stamp` 1e-9; `reflect_budget` 1; `cont_max_poles` 64 (records); `asym_order` 12 terms; `barnes_max_params` 16 Gamma factors; `contour_nodes` 400 (initial), up to `4096` with adaptive refinement; `contour_halfwidth` from the decay data (default `T = 40` for Gamma-type decay, `T = 3000` for `1/t**2` decay); `grid_n_max` `2**20`; `h_min` from the tolerance (7.12); hand-off wait deadline 50 ms (`E16098` recorded only if the rung was mandatory). Exceeding the *ladder or wall* budget raises `E16097` and leaves the numeric fallback available.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consed sub-signals are shared across requests. Before planning each signal the **simplifier** performs only symbol-preserving rewrites: constant folding, `x**a * x**b -> x**(a+b)`, `exp(-a x) * exp(-b x) -> exp(-(a+b) x)`, `H(1 - x) * H(1 - x) -> H(1 - x)`, merging nested power-affine arguments (7.3), `ln(1/x) -> -ln(x)`, cancellation of common factors in rational signals (gcd), duplication-formula merging of Gamma factors (7.5.1). Expansion only when it creates a table hit. Every rewrite is **strip-aware**: `x**a * x**(-a)` is `1` (empty strip!) — a rewrite never turns a signal with a non-empty strip into one with an empty strip, nor changes the strip by cancelling a singular term (`sin(x)/x` has the removable singularity at `0`, value `1`, strip `(0, 2)`, leaf row 159, a hole of measure zero).

## 9.4 `[TEC]` Transform cost units and budgets shared with the sibling engines

Cost units are TEC 9.4: one **table probe** = 1; one **rung application** = 8; one **real flop** of a numeric plan = `1/64`. The shared budget names (`ladder_budget`, `peel_budget`, `n_points`, `tol_stamp`, `duality_depth` (used here as `reflect_budget`), `handoff_deadline`) are `TecConfig` fields (FST 14); the MST adds its own **method budgets** in `MstConfig`: `contour_nodes`, `contour_halfwidth`, `cont_max_poles`, `asym_order`, `barnes_max_params`, `grid_n_max`, `h_min`, `strip_margin` (distance of sample lines from the strip boundary).

---

# 10. CROSS-ENGINE HAND-OFFS

## 10.0 `[TEC]` The hand-off protocol

All hand-offs follow TEC 10.0 ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md), `TecHandoff` with `request_id` = content hash of the typed payload, `deadline_tc`, `peer_tree_sha_lo`, `mandatory`; replies after the deadline are ignored for this plan but cached; a peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals). `TecPeer` codes are those of TEC 10.0 (0 Deriv, 1 PartialFractions, 2 Limits, 3 Series, 4 Integral, 5 Residue, 6 FuncApprox, 7 Solve, 8 FactorExpand, 10 Laplace, 11 Z, **12 Mellin = this engine**, 13 Hankel, 14 Sequences; the Fourier engine is the TEC owner and is addressed through the sibling channel of 10.6).

| # | Peer engine | Document | Phase / opcode block |
| :-: | :--- | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) | 5.5 / `0x70..0x7F` |
| 1 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md) | 5.10 / `0xC0..0xCF` |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) | 5.7 / `0x90..0x9F` |
| 3 | Series engine | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) | 5.8 / `0xA0..0xAF` |
| 4 | Integral engine | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) | 5.6 / `0x80..0x8F` |
| 5 | Residue engine | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) | 5.9 / `0xB0..0xBF` |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../../math/functional-approx/functional-approx.md) | 5.17 / `0x0130..0x013F` |
| 10-13 | Sibling transforms | [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) (5.12 / `0xE0..0xEF`, TEC owner), [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md) (5.13 / `0xF0..0xFF`), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md) (5.14 / `0x0100..0x010F`), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md) (5.16 / `0x0120..0x012F`) | as listed |
| 14 | Sequences engine | [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), catalog [`sequences.md`](../../math/sequences/sequences.md) | 5.11 / `0xD0..0xDF` |

## 10.1 Derivative GST: property proofs, parameter derivatives, and the exact adjoint rules

**Direction 1 (MST asks).** (a) `f'`, `f^(n)` to check the derivative rules on a concrete signal; (b) **`F^(n)(s)`** of a result expression for the logarithm-multiplication rule `M{(ln x)**n f} = F^(n)` (`Gamma'(s) = Gamma(s) psi(s)` for `e**(-x)`, leaf 207); (c) **parameter derivatives** of a closed-form symbol; (d) `d/ds` of residue expressions in the Barnes planner. Wire types: the IST's `DerivRequest`/`DerivReply`.

**Parameter derivatives and the Leibniz certificate.** `d/dp M{f(x; p)}(s) = M{d f/dp}(s)` (differentiation under the integral sign) holds when `d f/dp` has an integrable majorant `x**(sigma - 1) g(x)` **uniformly for `p` near `p_0` and for `s` in a compact sub-strip**; the Mellin-specific extra condition is that **the strip does not move with `p`** (otherwise the derivative lives on a different strip):

```vetra
$struct: MstLeibnizPlan {
    u32 inner_request;          # request for M{d f/dp}, planned by the MST like any request (or the closed form differentiated directly)
    u8  conditions_ok;          # 1: certificate below holds
    u8  certificate;            # 0 closed form differentiated directly, 1 dominated convergence with a p-independent strip, 2 strip depends on p (derivative on the moved strip only), 3 none
}
```

For a closed-form result the GST differentiates the result expression itself (certificate 0): *checked*, `F(s; a) = (1/2) a**(-s/2) Gamma(s/2)` (row `e**(-a*x**2)`, strip `Re s > 0` independent of `a`), `dF/da = -(s/(2a)) F`; at `a = 2`, `s = 1.5 + 0.5i` this is `-0.1326071756 + 0.0146417196i`, and the central difference of the defining integral (`h = 1e-5`) gives the same to `1e-10`. This is also the **scaling rule seen as a derivative**: `d/da M{f(a x)}|_(a=1) = -s F(s) = M{x f'}` (the Euler rule).

**Direction 2 (the GST asks): the exact adjoint rules.** The transform is **linear**; its adjoint is published as an explicit plan (`adjoint_plan`) so that the GST never differentiates through a log-grid kernel. **Conventions of cotangents** are those of FST 10.1 (`X_bar = dL/dRe X + i dL/dIm X`, `<a, b> = Re sum conj(a_k) b_k` discrete; Lebesgue measures for the continuous case), with the **weights stated below**.

| # | Operator | Adjoint (exact) | Verified |
| :-: | :--- | :--- | :--- |
| 1 | continuous `M_c : L2(x**(2c-1) dx) -> L2(dt)`, `(M_c f)(t) = F(c + i t)` | `M_c^* G (x) = x**(-c) integral G(t) x**(-i t) dt = 2*pi * M_c^(-1) G` (**same constant as Fourier convention A**, FST 10.1 rule 1); unitary form `M_D = M_c/sqrt(2*pi)` has `M_D^* = M_D^(-1)` | `f = e**(-x)`, `c = 1`, `G = e**(-t**2)`: `<M f, G> = integral conj(Gamma(1 + i t)) e**(-t**2) dt = 1.34068722475`; `<f, M^* G> = integral e**(-x) sqrt(pi) e**(-(ln x)**2/4) dx = 1.34068722475` (difference `1.5e-14`) |
| 2 | bilinear (non-conjugate) pairing | transpose = the same kernel: `(M^T g)(x) = integral g(s) x**(s-1) ds` along the line | by definition |
| 3 | scaling parameter `a` in `M{f(a x)}` | `d/da` as in the Leibniz plan; cotangent of `a`: `a_bar = Re( conj(X_bar) * (-(s/a) a**(-s) F) )` (complex-gradient convention of FST 10.1) | closed form |
| 4 | **log-grid forward** `A = h * D_phase * W_conj * D_c` (`D_c = diag(e**(c u_k))`, `W_conj[m, k] = e**(2*pi*i*m*k/N)`, `D_phase = diag(e**(i w_m u_0))`) | `A^H F_bar = h * D_c * W * D_phase^* F_bar`: `g_bar_k = Re( h e**(c u_k) sum_m F_bar_m e**(-i w_m u_0) e**(-2*pi*i*m*k/N) )` for **real** `g`; the FFT plan is the FST's with the conjugate kernel (FST 10.1 rule 2) | `N = 8`, `h = 0.3`, `u_0 = -1`, `c = 0.8`, random complex `F_bar`: `<A g, F_bar> = 1.51755039052` on both sides (`1e-16`) |
| 5 | log-grid **inverse** `f_k = x_k**(-c) (1/(N h)) sum_m F_m e**(-i w_m u_k)` | conjugate transpose: `F_bar_m = (1/(N h)) sum_k f_bar_k x_k**(-c) e**(i w_m u_k)` (the forward grid kernel with `x_k**(-c)/(N h)` weights) | structural |
| 6 | multiplier operator `y = M^(-1)(m * M x)` on the unitary line `c = 1/2` | `x_bar = M^(-1)(conj(m) * M y_bar)`; on `Re s = 1/2`, `conj(m(s)) = m^*(1 - s)`: **Hardy `1/(1 - s)` has adjoint dual Hardy `1/s`** (leaves 382-383) | symbol identity `conj(1/(1/2 - i t)) = 1/(1/2 + i t)` |
| 7 | Mellin convolution `y = f *_* g` | in symbol space multiplication by `G`; adjoint multiplication by `conj(G)` = the Mellin correlation (leaf 70) | follows from 1 |
| 8 | symbol of a probability family `M_X(s; theta)` | `d ln M / d theta` by the GST on the Gamma-quotient normal form (digamma factors: `Gamma(k, theta)`: `psi(k + s - 1) - psi(k)`) | closed form |
| 9 | reflection `x -> 1/x`, argument power `x -> x**p` | permutation / dilation of the `s`-axis: `(F(s) -> F(-s))`, `(F(s) -> F(s/p)/abs(p))`, adjoints are the inverse maps with the Jacobian | closed form |

The adjoint plan is emitted as an `MT_ADJOINT` op (12.5) pointing at the **same log-grid plan with the conjugate kernel and the scaled constants above**.

## 10.2 Integral engine: defining integrals, Parseval integrals, Bromwich integrals

The IST ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) hands integrals of the shape `integral_0^inf x**(s-1) f(x) dx` and `(1/(2*pi*i)) integral F(s) x**(-s) ds` to the MST as `TransformRequest{kind = 4 (Mellin)}`; the MST answers with `TransformReply{expr, strip_of_convergence}` where the strip is `(alpha, beta)` of 7.7 (a half-plane, a strip, the plane, or empty with `E16092`). In the other direction the MST calls the IST for: (a) the **defining integral** on a table miss (rung 17; request `integral(0..inf) x**(s-1) f(x) dx` with `s` a parameter inside the strip, wish `Both`); (b) the integrals of the **Plancherel/Parseval stamp** (`integral abs(f)**2 x**(2c-1) dx`, and the `1/(2*pi)` line integral of `abs(F)**2`); (c) **definite integrals that are Mellin values** (`integral x**3/(e**x - 1) dx = Gamma(4) zeta(4)`, 7.11). **Cycle guard**: the MST never calls the IST for an integral that the IST produced from the MST in the same plan (`request_id` chain depth 2); an IST-origin request that misses the table is answered by the numeric ladder.

## 10.3 Residue engine (inversion sums, Mellin-Barnes)

The MST **owns the closing decision and the arc-vanishing proof** (7.9, 7.10.2) and asks the residue engine only for poles and residues, using the IST's wire types extended by one contour code:

```vetra
$struct: ResidueRequest { u32 f; u32 var; u8 contour; u32 param; u8 want; u64 tc; }   # f = F(s) * x**(-s), s the variable, x a symbolic parameter
# contour: 0 upper semicircle, 1 lower semicircle, 5 indented (PV), 6 Barnes (separate pole families; PENDING CONVENTION)
# want = 1: individual (location, order, residue_expr) so that the x-dependence stays symbolic; ONE call per side serves every x regime
```

The poles of `F(s) x**(-s)` do not depend on `x` (`x**(-s)` is entire), so **one request per side** (left of the line, right of the line) yields residue expressions containing `x**(-s_k)` (with `(ln x)**j` factors at multiple poles). Reply failures (essential singularity on the contour, a non-isolated singularity, a pinch) fall to numerics or `E16095`.

## 10.4 Series and sequences engines

([`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md)) Uses: (a) **Laurent coefficients** of non-Gamma symbols at each pole (the principal parts of 7.8); (b) sums of residue series (Slater `pFq`, zeta values `zeta(-n)`, Bernoulli numbers: `zeta(-k) = -B_(k+1)/(k + 1)`); (c) **abscissa of absolute convergence** and Euler products of Dirichlet series (multiplicative coefficient recognition, leaves 241-242); (d) Euler-Maclaurin / zeta-regularised expansions (leaves 351-352); (e) the expansion of `f` itself at `0+`/`+inf` when the symbol is not available in closed form (used backwards to *construct* the pole table); (f) saddle-point asymptotics (leaf 358). Wire type: the IST's `SeriesRequest`/`SeriesReply`; for sequences, coefficient-sequence recognition `a[n] -> closed form`.

## 10.5 Limits engine (strip, growth, decay, removable singularities)

The MST uses the limits engine ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md); wire types `LimitRequest`/`LimitReply`) for: (a) the **growth exponents** `alpha_x0`, `beta_xinf` that **define the fundamental strip** (leading exponent of `abs(f)` at `0+` and `+inf`, 7.7); (b) the **decay order of `F` along vertical lines** (Stirling: `abs(Gamma(sigma + i t)) ~ sqrt(2*pi) abs(t)**(sigma - 1/2) e**(-pi*abs(t)/2)`), which decides the converse-mapping hypothesis (7.10.1), convergence of the Bromwich integral and the arc decision of 7.9; (c) **boundary terms** of the Euler/derivative rules (`x**s f(x) -> 0` at both ends); (d) removable singularities (`sin(x)/x` at `0`, `ln abs(1 - x)` integrable singularity); (e) the value of a symbol at a removable point of the continued function.

## 10.6 Sibling transforms: exponential change of variable with exact strip mapping

All three siblings share the TEC; the relations the MST uses, with the **exact mapping of the strip**:

| Sibling | Relation (leaves) | Strip / region mapping | Direction |
| :--- | :--- | :--- | :--- |
| **Laplace (bilateral)** | `g(t) = f(e**(-t))`: `M{f}(s) = L_B{g}(s)`, **same `s`** (leaf 45) | strip `(alpha, beta)` = the region of convergence `alpha < Re s < beta` (identical) | both: Laplace asks the MST for power-law kernels; the MST asks Laplace for `exp`-structured signals |
| **Laplace (one-sided)** | `f` supported on `(0, 1]` (`t = -ln x >= 0`): `M{f}(s) = L{g}(s)`; `f` supported on `[1, inf)`: `M{f}(s) = L{g(-t)}(-s)` | right half-plane `Re s > alpha`; left half-plane `Re s < beta` | the piecewise split of 4.4 maps to the two Laplace pieces |
| **Fourier** ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md)) | `F_A{g(t) e**(-c t)}(w) = M{f}(c + i w)` with `F_A{h}(w) = integral h(t) e**(-i w t) dt` = **convention A of the FST registry** (`ca = 1`, `cb = -1`) (leaf 46) | the weighted function `g e**(-c t)` is Fourier-transformable (`L1`) iff `c` is in the strip: **the strip is the set of admissible exponential weights** (the FST's `strip_sigma` role); `c` outside -> `E16095` | the MST asks the FST for the Fourier-line form; the FST asks the MST for homogeneous-kernel Gamma factors |
| Fourier conventions B, C, D | `A -> B`: `w = 2*pi*xi`, `M(c + 2*pi*i*xi)`; `A -> C`: divide by `sqrt(2*pi)`; `D` (`cb = +1`): `M(c - i w)` | strip untouched (only `Im s` is rescaled/reflected); the FST registry (FST 7.2) executes it | via TEC 7.2 |
| **Hankel** ([`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md)) | `M{H_nu f}(s) = 2**(s-1) Gamma((nu + s)/2)/Gamma(1 + (nu - s)/2) * M{f}(2 - s)` (leaf 51, row 312) | strip `(-Re nu, 3/2) ∩ (2 - beta, 2 - alpha)` | the MST hands radial n-D Fourier requests of order `n/2 - 1` to the Hankel engine and receives its Mellin symbol |
| **Z** ([`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md)) / Dirichlet series | `M{ sum_n a_n e**(-n x) }(s) = Gamma(s) A(s)` (rows 247-262) with `sum_n a_n e**(-n x)` the Z-transform generating function at `z = e**x`; the engine asks the Z engine for rational-exponential generating functions, then transforms in `x` | strip `(sigma_a, inf)` (abscissa of `A`) | MST -> Z for closed generating functions; Z -> MST never |
| **Reflection formulas** (rows 48-51, 308-312) | Laplace `M{L f}(s) = Gamma(s) M{f}(1 - s)`; Stieltjes `(pi/sin(pi*s)) M{f}(1 - s)`; cosine `Gamma(s) cos(pi*s/2) M{f}(1 - s)`; sine `Gamma(s) sin(pi*s/2) M{f}(1 - s)` | kernel strips `(0, inf)`, `(0, 1)`, `(0, 1)`, `(-1, 1)` **intersected with the reflected strip `(1 - beta, 1 - alpha)`** | rung 16, `reflect_budget` 1 |

*Checked*: the Fourier route for `f = e**(-x)`, `c = 1`, `w = 0.7`: `F_A{e**(-e**(-t)) e**(-t)}(0.7) = 0.67282539 - 0.20285244i = Gamma(1 + 0.7i)`; the reflection `M{L f}(s) = Gamma(s) M{f}(1 - s)` with `f = e**(-x)` (`L f = 1/(1 + p)`): `Gamma(s) Gamma(1 - s) = pi/sin(pi*s)` at `s = 0.3 + 0.4i`: `1.4801077350 - 0.9142014799i` on both sides, and the strip is `(0, inf) ∩ (1 - inf, 1 - 0) = (0, 1)` as in the row `1/(1 + x)`; the Hankel relation for `f = e**(-r**2/2)` (`H_0 f = f`): at `nu = 0`, `s = 1` the right-hand side is `2**0 Gamma(1/2)/Gamma(1/2) * M{f}(1) = M{f}(1) = 2**(-1/2) Gamma(1/2) = 1.2533141373`, identical to the left-hand side `M{e**(-k**2/2)}(1)`, and the symbol identity `2**(s/2-1) Gamma(s/2) = 2**(s-1) Gamma(s/2)/Gamma(1 - s/2) * 2**((2-s)/2-1) Gamma((2-s)/2)` holds at `s = 1` to `1e-16`; the FST's homogeneous-kernel row `F{abs(t)**(-1/2)} = 2 Gamma(1/2) sin(pi/4) abs(w)**(-1/2) = sqrt(2*pi) abs(w)**(-1/2)` is `2 *` the Abel value `M{cos}(1/2) = sqrt(pi/2)` (`2.5066283 = 2 * 1.2533141`).

## 10.7 Functional-approximation tree (numeric methods, grid design)

The numeric rules of 7.12 are owned by the functional-approximation tree ([`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)). The MST uses the IST's `QuadRequest`/`QuadReply` with `regularity = 2 (oscillatory)` and `aux = ln x` for the Bromwich line, plus one MST-specific request (**PENDING CONVENTION** name):

```vetra
$struct: MstGridRequest {       # grid design for a log-grid transform
    u32 kernel;                 # evaluable signal or symbol (a plan handle)
    f64 c;                      # bias line (strip interior)
    f64 x_lo; f64 x_hi;         # extent from the truncation criteria of C2
    f64 w_eps;                  # log-band-limit from C3
    f64 sector;                 # analytic sector theta (C4): h from e**(-2*pi*a/h) <= tol
    f64 tol_abs; f64 tol_rel;   # the ERROR TARGET
}
```

Replies carry the estimate, the error estimate, the evaluations used and `rigorous` (only for proved bounds). The MST owns the **target**, the **strip/regularity hints** (analyticity sector, truncation exponents, oscillation) and the **independent verification**: a second method of a different family (contour quadrature versus log-grid) must agree at the target tolerance.

## 10.8 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of a denominator / transcendental equation / maximiser | zeros of rational symbols (7.10.2 rung 3), exponents of wedge and crack problems `sin(2*s*alpha) = +- s*sin(2*alpha)` (leaf 307), the maximiser of `abs(m(1/2 + i t))` for operator norms (7.14), zeros of `zeta`-type factors for stamps |
| Factor/expand engine | factorisation of `s*(s + 1) - a*s + b`, Gauss multiplication and cancellation of Gamma factors | Euler-type symbols (7.3), unification (7.5.1) |
| Partial fractions | proper rational symbols | rung 3 of 7.10.2, `1 - s` / `s` Hardy-type factors |

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `mst_summary(def_id, typed_ast_hash, tree_sha)`. A callee used as a signal is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; recursion iterates `depends_on_param` to a fixed point (monotone, finite lattice).
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's MST, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; a **tree epoch/SHA change** (new or patched rule) invalidates exactly the MSTs that used a changed leaf; a **peer SHA change** invalidates the plans that used that peer's rules; a change of the **default convention**, of the **default line policy** or of the **log-grid cost table** invalidates all plans keyed with the old value.
- **Cache keys** include the tree SHA-256 and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one MST per instantiation; rule programs are shared through the tree's hash-consing; log-grid plans and twiddle tables per `(N, h, u_0, c, kind)`.
- **Stale numeric results**: a plan that fell to a contour or log-grid realisation records its tolerance, grid and seed; changing any of them invalidates only that plan.

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, depends_on_param, plan handles, strips
    ClassMstSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params,
                           strip_by_param: parametric strips (guard on the params), pole_tables: exported }
for each $ppl P:
    stages = P.stage_list
    for each maximal stage run  [mellin | imellin]* -> pointwise symbol -> [imellin | mellin]*:
        build one MellinOperator { symbol, strip, line c, fwd/inv pair, convention }          # cancels transforms, hoists the symbol
```

- **Probability classes** (`density(x; params)`, method `moment(s)`): the class summary records the **moment strip as a function of the parameters** (`Gamma(k, theta)`: `Re s > 1 - k`), the closed-form symbol and its pole table (tail exponents); `d moment/d param` is analytic through the Leibniz plan (10.1), so likelihood gradients never differentiate through a numeric transform.
- **Cauchy-Euler solvers** (`x**2 u'' + a x u' + b u = f`): the **characteristic polynomial** `s**2 + (1 - a) s + b` is hoisted; the class exports the roots and the solution's behaviour at `0`/`inf` (pole sides); the **line is chosen by the boundary conditions** (the root nearest the strip decides which particular solution, 4.6).
- **Mellin-multiplier pipelines** (`mellin -> * m(s) -> imellin`, Hardy/Stieltjes/Riemann-Liouville): fused into one `MellinOperator`; the *line* is the unitary line `1/2` for `L2` statements; operator norms exported (7.14).
- **Harmonic-sum and Lambert-series generators**: the Dirichlet-series symbol and its abscissa are exported so downstream plans intersect the strip at compile time; summatory-function classes export the Perron main-term plan (7.11).
- **Meijer-G / Fox-H profile classes**: the unified `(p, q, m, n, a, b)` normal form and its pole families are exported, so `evaluate` is a closed Gamma-quotient program plus the closing decision.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `mst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `mst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `mst_region` | `(request_id)` | matched signal; growth data (limits `$handle`) | no |
| `mst_rung[k]` | `(request_id, technique, attempt)` | region; sub-request results | no |
| `mst_convert` | `(leaf, from_conv, to_conv)` | matched leaf | no (pure, memoised) |
| `mst_unify` | `(symbol hash)` | unification of 7.5.1 | no (pure, cached) |
| `mst_poles` | `(symbol hash, strip)` | pole table (exact or from series/limits `$handle`) | no (pure, cached) |
| `mst_plan_grid` | `(N, h, u_0, c, kind)` | cost table | no (pure, cached) |
| `mst_handoff[e]` | `TecHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `mst_verify` | `(result_id)` | result; a different-route plan | no |
| `mst_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `mst_plan` | `(def_id, request, wish, tol, convention, line, O)` | verified results | no |
| `mst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `Residue` left closing and `Barnes` identification on a Gamma-quotient inverse; contour quadrature and log-grid for the independent verification) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6; the losers are cancelled and their partial results kept in the memo cache. Independent **terms of a sum**, independent **pole families** and independent **axes of an n-D transform** are independent tasks.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per tree SHA |
| Log-grid plan / twiddle publish | 1 atomic release store | once per `(N, h, u_0, c, kind)` |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15 % for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16097` with `queue_full` detail). Hand-off tasks use their own bounded ring per peer. Pole-table and unification tasks are single-flight per symbol hash.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains; log-grid kernels and Gamma-quotient coefficient tables follow the same rule.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic path** (adaptive contour quadrature for inverse requests, the defining integral in `u = ln x` for forward ones) while the optimised plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `MT_*` opcode group in the **extended `u16` block `0x0110..0x011F`** (**PENDING CONVENTION**: the sample ISA of interpreter-engine section 3.2 lists `0x01..0x60`; blocks are GST `0x70..0x7F`, IST `0x80..0x8F`, limits `0x90..0x9F`, series `0xA0..0xAF`, residues `0xB0..0xBF`, partial fractions `0xC0..0xCF`, sequences `0xD0..0xDF`, Fourier `0xE0..0xEF`, Laplace `0xF0..0xFF`, Z `0x0100..0x010F`, **Mellin `0x0110..0x011F` (this spec)**, Hankel `0x0120..0x012F`, functional approximation `0x0130..0x013F`).

| Opcode | Name | Meaning |
| :-: | :--- | :--- |
| `0x0110` | `MT_EVAL_CLOSED` | evaluate a closed-form symbol program at a complex `s` |
| `0x0111` | `MT_CONV` | convention remap (affine map in `s` of 7.2) applied to a program or buffer |
| `0x0112` | `MT_PROP` | property chain step (scaling / power / argument power / Euler / derivative) |
| `0x0113` | `MT_STRIP` | strip guard: membership of `Re s` in `(alpha, beta)`, strip algebra step (8.1) |
| `0x0114` | `MT_CONT` | meromorphic continuation with the pole table: evaluates the continued symbol, regular part at a pole |
| `0x0115` | `MT_SPEC` | Gamma-quotient evaluator (log-Gamma / Stirling) for the unified special-function symbol |
| `0x0116` | `MT_BARNES` | Mellin-Barnes contour evaluation (line / indented) |
| `0x0117` | `MT_RESIDUE_SUM` | inversion by a residue series (left or right closing, with `ln x` terms) |
| `0x0118` | `MT_ASYM` | asymptotic expansion program with order and remainder exponent |
| `0x0119` | `MT_HARM` | harmonic / Dirichlet / q-sum evaluation, Perron main terms |
| `0x011A` | `MT_LOGGRID` | log-grid resample / extent and bias weighting |
| `0x011B` | `MT_FFTLOG` | log-grid transform through the FST FFT plan (forward / inverse / convolution) |
| `0x011C` | `MT_ADJOINT` | adjoint plan entry (10.1) |
| `0x011D` | `MT_STAMP` | round-trip / Parseval / pairing / quadrature check (debug and strict builds) |
| `0x011E` | `MT_MOMENT` | moment / Mellin-convolution of random variables (products, ratios, powers) |
| `0x011F` | `MT_DIST` | distribution / line result: pole or singular set + `pair(phi)` entry |

- **Tier-2**: stencils for `MT_STRIP`, `MT_PROP` chains, `MT_SPEC` (batched over `s`), `MT_LOGGRID` weights.
- **Tier-3**: closed forms enter the sea-of-nodes graph (vectorization of the Gamma-quotient evaluator across `s` and across independent parameters); contour evaluations are vectorized across nodes; Mellin-multiplier pipelines fused (11.1).
- **Deopt**: a guard failure (`MT_STRIP`: evaluation outside the strip without a `Continued` plan; a pole hit; a log-grid condition C1-C5 violated by a runtime extent) raises `$deopt` to Tier-1, which evaluates the regular part / the safe plan; the plan is re-specialized in the background.

## 12.6 Determinism

MST node numbering is the AST id; region dense indices are assigned in post-order; pole tables and sets are emitted in sorted order (`Re`, then `Im`, then order); regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `MstTechnique` value among *verified* results, then smallest expression node count, then hash-cons id), never by completion order; sample points `s_j`, `x_j`, test-function parameters and Monte-Carlo streams come from a **deterministic PRNG seeded by (node id, plan hash)**. **Log-grid plans are bit-reproducible**: plan choice from the cost model only, twiddle tables computed once per `(N, sign)` in extended precision and rounded, a fixed summation order, parallel splitting only along independent sub-transforms and batch entries. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, LOG-GRID KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [s or x]) -> value` (closed form evaluated, expansion, or transform program) with its **convention label**, result type, **strip** and continuation status; `Distribution`/line results expose `pair(phi)` and the singular set; asymptotic results expose the order and remainder | strip guard (`MT_STRIP`) and error `E16095` on violation |
| Derivative GST | `MstLeibnizPlan` and **adjoint plans** (10.1), summaries with strips | `conditions_ok` certificate; exact scales of 10.1 |
| Weights Update & Backpropagation Engine ([`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)) | adjoint plans for scale-equivariant layers (Mellin-convolution layers, log-polar front ends, leaf 226); parameter gradients of closed-form symbols | rules 1, 4, 6 of 10.1 |
| Symbolic algebra / simplifier | expression handle + convention + type + strip + continuation + stamp | stamp is never upgraded |
| `$std::stats` / `$std::advmath` | moment functions with strips, tail exponents, Dirichlet symbols, Euler solvers, operator norms | `err_bound`, `err_is_rigorous`, exactness class, seed |
| Documentation / query tooling | the technique trail (`--emit=mt-trace`) including chosen lines, crossed poles and conversions | deterministic order |

## 13.2 VIR `mt.*` group (PENDING CONVENTION)

`mt.eval_closed`, `mt.conv`, `mt.prop`, `mt.strip`, `mt.cont`, `mt.spec`, `mt.barnes`, `mt.residue_sum`, `mt.asym`, `mt.harm`, `mt.loggrid`, `mt.fftlog`, `mt.adjoint`, `mt.stamp`, `mt.moment`, `mt.dist`. These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*`, the IST's `integ.*` and the FST's `ft.*` groups; they map one-to-one onto the opcodes of 12.5.

---

# 14. PUBLIC API (`$std::tree::mellin::shadow`)

```vetra
at $env:$path::$default <- "std.tree.mellin" get { "MellinTree", "MellinTreeBuilder", "MellinEmitter", "MellinBarnesResidue", "MellinEpochGuard", "ExprDag" }
# TecConventionRegistry, TecPairIndex, TecConfig, TecHandoff: shared TEC classes, defined in the FST document (14, 10.0); the Mellin registry adds the labels of 7.2 and the strip-aware reverse index of 6.9.

$struct: MstConfig {
    $field: TecConfig tec;                  # shared budgets and policies (ladder_budget, peel_budget, n_points, tol_stamp, duality_depth = reflect_budget, handoff_deadline_us, strict, convention_policy, allow_unverified)
    $field: TecConvention convention;       # default A (ca = 1, cb = +1)
    $field: MelConventionExt convention_ext;
    $field: u8  default_line;               # 0 Center-of-leftmost-strip, 1 Strict (require c), 2 Unitary (c = 1/2 when inside)
    $field: u8  allow_line;                 # 1 = return line transforms of homogeneous powers (7.6)
    $field: u8  allow_formal;               # 1 = sums of disjoint strips as Formal
    $field: u32 max_region_nodes;           # safety cap, default 4_194_304
    $field: u32 inline_budget;              # callee inline threshold (VIR cost units)
    $field: u8  allow_numeric_fallback;
    $field: u8  native_ok;
    $field: u16 contour_nodes; $field: f64 contour_halfwidth;
    $field: u16 cont_max_poles; $field: u8 asym_order; $field: u8 barnes_max_params;
    $field: u32 grid_n_max; $field: f64 h_min; $field: f64 strip_margin;
    $field: u32 lanes_pow2;
    $field: u32 max_eval_text_bytes;
}

$cls: "MstRuleAutomaton" {                  # compiled RegexSet of transitions
    $static $method: "compile"(&MellinTree tree, &RegexLimits limits) -> $handle[Result[$own MstRuleAutomaton, MstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "MellinShadowTree" {                  # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[MstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"strip_of"($self_ref, u32 request_node) -> &MelStrip;
    $mtd:"region_of"($self_ref, u32 request_node) -> &TecRegion;
    $mtd:"summary"($self_ref) -> &FunctionMstSummary;
}

$cls: "MstBuilder" {
    $static $method: "new"(&MellinTree tree, &MstRuleAutomaton automaton, MstConfig cfg) -> MstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[MellinShadowTree, MstError]];         # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[MellinShadowTree, MstError]];              # regex lexer path
}

$cls: "MstStripAlgebra" {                   # 7.7, 8.1: pure functions on MelStrip
    $static $method: "standard"() -> MstStripAlgebra;
    $mtd:"intersect"($self_ref, &MelStrip a, &MelStrip b) -> MelStrip;                  # Empty when disjoint
    $mtd:"minkowski"($self_ref, &MelStrip a, &MelStrip b) -> MelStrip;                  # products
    $mtd:"affine"($self_ref, &MelStrip a, f64 scale, f64 shift) -> MelStrip;            # power multiplication, argument power (scale < 0 reflects)
    $mtd:"reflect_pair"($self_ref, &MelStrip a, f64 c0) -> MelStrip;                    # (c0 - hi, c0 - lo): correlation, Laplace/Stieltjes/Hankel reflection
}

$cls: "MstUnifier" {                        # 7.5.1: special-function normal form
    $static $method: "new"(MstConfig cfg) -> MstUnifier;
    $mtd:"unify"($self_ref, u32 symbol_expr) -> Option[(u8 m, u8 n, u8 p, u8 q, $arr[f64] a, $arr[f64] b, f64 rho)];
    $mtd:"pole_families"($self_ref, u32 symbol_expr) -> ($arr[MelPole] left, $arr[MelPole] right);
    $mtd:"strip"($self_ref, u32 symbol_expr) -> MelStrip;                                # pole strip; asymptotic strip supplied by the limits hand-off
}

$cls: "MstGridPlanner" {                    # 7.12
    $static $method: "new"(MstConfig cfg) -> MstGridPlanner;
    $mtd:"plan"($self_ref, u32 n, f64 h, f64 u0, f64 c, u8 kind, u8 exact) -> MstLogGrid;     # cost model only; deterministic
    $mtd:"design"($self_ref, &MstGridRequest req) -> MstLogGrid;                              # chooses h, N from the conditions C1-C5
    $mtd:"cost"($self_ref, u32 n) -> u64;
}

$cls: "MstPlanner" {
    $static $method: "new"(&MellinTree tree, &MstPeers peers) -> MstPlanner;
    $async $mtd:"plan"($self_ref, &MellinShadowTree mst, u32 request_node, MstWish wish, f64 tol, f64 line_c, u64 tc) -> $handle[Result[MstPlan, MstError]];    # stages D-E
}

$struct: MstPeers {                         # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle partial_fractions; $field: $handle limits; $field: $handle series; $field: $handle sequences;
    $field: $handle integral; $field: $handle residue; $field: $handle func_approx; $field: $handle solve; $field: $handle factor_expand;
    $field: $handle fourier; $field: $handle laplace; $field: $handle z; $field: $handle hankel;
}

$cls: "MstEmitter" {
    $static $method: "new"(&MellinEmitter emitter) -> MstEmitter;
    $async $mtd:"emit_vir"($self_ref, &MstPlan plan, u64 tc) -> $handle[Result[$buf[u8], MstError]];               # mt.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &MstPlan plan, u64 tc) -> $handle[Result[$buf[u8], MstError]];          # Tier-1 MT_* ops (0x0110..0x011F)
    $async $mtd:"emit_grid_kernels"($self_ref, &MstPlan plan, u64 tc) -> $handle[Result[$arr[u32], MstError]];     # Tier-2/3 kernel ids
    $async $mtd:"emit_adjoint"($self_ref, &MstPlan plan, u64 tc) -> $handle[Result[MstPlan, MstError]];            # adjoint plan of 10.1
}

$cls: "MstAsyncService" {                   # query-cached async front
    $static $method: "start"(&MellinTree tree, MstPeers peers, MstConfig cfg) -> MstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionMstSummary, MstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, MstWish wish, f64 tol, f64 line_c, u64 tc) -> $handle[Result[MstPlan, MstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, MstWish wish, f64 tol, u64 tc) -> $handle[Result[MstPlan, MstError]];   # $eval path, canonical-hash cached
    $async $mtd:"transform"($self_ref, TransformRequest req, u64 tc) -> $handle[Result[TransformReply, MstError]];             # IST-facing: kind 4
    $async $mtd:"leibniz_plan"($self_ref, u32 request_node, u32 wrt, u64 tc) -> $handle[Result[MstLeibnizPlan, MstError]];      # called by the derivative GST
    $async $mtd:"adjoint_plan"($self_ref, u64 plan_hash, u8 mode, u64 tc) -> $handle[Result[MstPlan, MstError]];                # called by the derivative GST
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                   # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> MstPlanGuard;
    $mtd:"stats"($self_ref) -> MstStats;
}

$cls: "MstPlanGuard" {                      # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &MstPlan;
}

$struct: MstStats { u64 functions; u64 requests; u64 phf_hits; u64 rev_hits; u64 regex_candidates; u64 regex_verified; u64 conversions; u64 handoffs;
                    u64 handoff_timeouts; u64 closed_forms; u64 continued; u64 distributions; u64 asymptotics; u64 barnes; u64 grid_plans;
                    u64 numeric_plans; u64 stamp_failures; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `mst_request_lifecycle_fsm`

```vetra
$struct: $state_mst_unseen        { $id: 0; u64 def_id; }
$struct: $state_mst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_mst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_mst_region        { $id: 3; u32 requests; u32 poles_located; }
$struct: $state_mst_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_mst_converting    { $id: 5; u32 leaf; u8 from_label; u8 to_label; }
$struct: $state_mst_continuing    { $id: 6; u32 poles_crossed; f64 target_re; }
$struct: $state_mst_awaiting      { $id: 7; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_mst_verifying     { $id: 8; u32 result_id; u8 stamp_kind; }
$struct: $state_mst_planned       { $id: 9; u32 n_results; u64 cost_estimate; }
$struct: $state_mst_emitted       { $id: 10; u64 plan_hash; }
$struct: $state_mst_stale         { $id: 11; u64 old_plan_hash; u32 pins; }
$struct: $state_mst_failed        { $id: 12; str error_code; u32 node; }

$stmac: ($name <- "mst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_mst_unseen;

    $transition: ($from <- &$state_mst_unseen,      $to <- &$state_mst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_mst_classifying; }
    $transition: ($from <- &$state_mst_classifying, $to <- &$state_mst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_mst_matching; }
    $transition: ($from <- &$state_mst_matching,    $to <- &$state_mst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_mst_matching; }
    $transition: ($from <- &$state_mst_matching,    $to <- &$state_mst_region,      $guard <- (all_levels_matched == true))     { $current_state <- &$state_mst_region; }
    $transition: ($from <- &$state_mst_region,      $to <- &$state_mst_planning,    $guard <- (region_done == true))            { $current_state <- &$state_mst_planning; }
    $transition: ($from <- &$state_mst_planning,    $to <- &$state_mst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_mst_planning; }
    $transition: ($from <- &$state_mst_planning,    $to <- &$state_mst_converting,  $guard <- (convention_mismatch == true))    { $current_state <- &$state_mst_converting; }
    $transition: ($from <- &$state_mst_converting,  $to <- &$state_mst_planning,    $guard <- (conversion_done == true))        { $current_state <- &$state_mst_planning; }
    $transition: ($from <- &$state_mst_planning,    $to <- &$state_mst_continuing,  $guard <- (target_outside_strip == true))   { $current_state <- &$state_mst_continuing; }
    $transition: ($from <- &$state_mst_continuing,  $to <- &$state_mst_planning,    $guard <- (poles_bookkept == true))         { $current_state <- &$state_mst_planning; }
    $transition: ($from <- &$state_mst_planning,    $to <- &$state_mst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_mst_awaiting; }
    $transition: ($from <- &$state_mst_awaiting,    $to <- &$state_mst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_mst_planning; }
    $transition: ($from <- &$state_mst_planning,    $to <- &$state_mst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_mst_verifying; }
    $transition: ($from <- &$state_mst_verifying,   $to <- &$state_mst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_mst_planning; }
    $transition: ($from <- &$state_mst_verifying,   $to <- &$state_mst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_mst_planned; }
    $transition: ($from <- &$state_mst_planning,    $to <- &$state_mst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_mst_failed; }
    $transition: ($from <- &$state_mst_planned,     $to <- &$state_mst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_mst_emitted; }
    $transition: ($from <- &$state_mst_emitted,     $to <- &$state_mst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_mst_stale; }
    $transition: ($from <- &$state_mst_stale,       $to <- &$state_mst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_mst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8311..E8318` ([`mellin-tree-container.md`](./mellin-tree-container.md) section 13: `MellinRuleNotFound` E8311, `MellinDomainViolation` E8312, `MellinCatalogCorruptError` E8318) are *tree-lookup* errors carried unchanged inside `MstError` details; regex `E9290..E9299` (carried inside `MstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails; the IST's `E16001..E16008`, limits `E16011..E16018`, residues `E16021..E16028`, series `E16031..E16038`, sequences `E16041..E16048`, partial fractions `E16051..E16058`, the FST's `E16061..E16068`, Laplace `E16071..E16078`, Z `E16081..E16088`, Hankel `E16101..E16108` and functional-approximation `E16111..E16118` when a peer reply fails. The MST's own errors use the assigned block **`E16091..E16098`**; `E16099..E16100` are **left unused** for later MST extensions (`E16101` and above belong to the Hankel engine).

> **PENDING CONVENTION**: `MstError` -> `E16091..E16098` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16091..E16098")
$enum: MstError : u16 {
    MstNoMethod,            # E16091: ladder exhausted with no closed form and numeric fallback disabled; Opaque signal without @mt_rule; special-function symbol that does not unify and cannot be evaluated
    MstUndefined,           # E16092: no Mellin transform in any strip (f = 1, e**x, floor(x), x**a without allow_line), empty strip after a sum / product, or an undefined distributional operation
    MstVerifyFailed,        # E16093: every candidate result failed its stamp (round-trip / Parseval / pairing / quadrature mismatch, two numeric methods disagree)
    MstConventionError,     # E16094: unknown or unlabelled convention, a conversion or strip-map rule that is missing, or operands of one theorem in conflicting conventions / disjoint strips after conversion
    MstDomainViolation,     # E16095: evaluation outside the strip without a Continued plan, at a pole, on a boundary of the strip; a contour not inside the strip; a Barnes contour that cannot separate the pole families (pinch); an ambiguous line in strict mode
    MstTextError,           # E16096: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    MstBudgetExceeded,      # E16097: ladder budget, wall-time budget, pole-record budget, log-grid size / memory cap, build-queue backpressure or region-size cap exceeded
    MstHandoffFailed        # E16098: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: MstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }      # rung = MstTechnique where the failure occurred (255 = n/a)
$struct: MstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| `mellin(1, x, s)`, `mellin(exp(x), x, s)`, `mellin(floor(x), x, s)` (no strip) | `E16092` (`exp(x)` with a Laplace-engine note on growth; `floor(1/x)` is transformable) |
| `exp(-x) + 1/(1 + x)` handled as `x**a*H(1 - x) + x**b*H(x - 1)` with disjoint strips | `E16092` (each term keeps its strip; `Formal` only with `allow_formal`) |
| `imellin(Gamma(s), s, x)` with `c = 1/2` ok; with `c = -1/2` | the continued inverse `e**(-x) - 1` (typed `Continued`, subtracted terms recorded), **not** an error; with no line and `strict` -> `E16095` |
| evaluating `Gamma(s)` at `s = 0`, a homogeneous-power line transform pointwise | `E16095` (regular part and principal part returned in the detail) |
| contour `Re s = c` outside every strip of the symbol; unseparable Barnes families (`a_j - b_h` a positive integer) | `E16095` |
| plain product of two Mellin symbols from different conventions with a missing conversion | `E16094` |
| stamp mismatch beyond `tol_stamp`, two numeric methods disagree | `E16093`; candidate discarded, ladder continues first |
| `$eval` text too long / un-lexable | `E16096` |
| 256 rung applications used, more than `cont_max_poles` pole records, or a log-grid beyond `grid_n_max` | `E16097` (numeric fallback still available) |
| mandatory residue / series / limits call timed out | `E16098` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { MstDir, MstReqKind, MstNodeKind, MstMatchSource, MstTechnique, MstExact, MstWish, MstStripKind, MstContKind, MstInvMethod, MstFlag, MstError },
    $struct: { MstNodeHot, MstNodeCold, MelStrip, MelPole, MelRegionExt, MelConventionExt, MstLogGrid, MstPlan, FunctionMstSummary, MstConfig, MstStats,
               MstLeibnizPlan, MstGridRequest, MstErrorDetail, MstMatchError, MstPeers,
               $state_mst_unseen, $state_mst_classifying, $state_mst_matching, $state_mst_region, $state_mst_planning, $state_mst_converting,
               $state_mst_continuing, $state_mst_awaiting, $state_mst_verifying, $state_mst_planned, $state_mst_emitted, $state_mst_stale, $state_mst_failed },
    $obj:    { MstRuleAutomaton, MellinShadowTree, MstBuilder, MstStripAlgebra, MstUnifier, MstGridPlanner, MstPlanner, MstEmitter, MstAsyncService, MstPlanGuard },
    $stmac:  { mst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (Simpson with 2e4..8e5 panels in `u = ln x`, a Lanczos complex Gamma, direct Bromwich line integrals, trapezoid log-grid sums, exact integer sums for the arithmetic functions); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A: a class with a `$param` field: symbol, strip, Plancherel energy, parameter derivative

```vetra
$cls: "GaussKernel" {
    $field: $param[float64] a;                                                              # a > 0 by the guard
    $mtd:"symbol"($self_ref, c64 s) -> c64 { $ret mellin(exp(-self.a * x**2), x, s); }
    $mtd:"energy"($self_ref) -> f64 { $ret integrate(exp(-self.a * x**2)**2, x, 0, $inf); }       # Plancherel route at c = 1/2
    $mtd:"d_symbol"($self_ref, c64 s) -> c64 { $ret diff(mellin(exp(-self.a * x**2), x, s), self.a); }
}
```

| id | request / flat line | class | technique / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `pow/2 V C2` -> `A`; `mul/2 ...`; `neg/1`; `call:exp/1` | `Kexp_pow` | catalog row `e**(-a*x**2) (a > 0) -> (1/2) a**(-s/2) Gamma(s/2), Re(s) > 0` (P01.C02 / P03.C03), convention A | `PhfExact` | `Tabulated` |
| 2 | request `symbol`: `Cont1D`, forward | — | strip `(0, +inf)` = `RightHalf` (`alpha_x0 = 0`: `f(0) = 1`; `beta_xinf = +inf`), guard `Re a > 0`, `sector_theta = pi/4` (`e**(-a z**2)` decays for `abs(arg z) < pi/4`), flags `Real`, `Positive` | — | `Symmetry` (`F(conj s) = conj F(s)`) |
| 3 | request `energy` | — | `integral e**(-2 a x**2) dx = (1/2) sqrt(pi/(2a))`; **Plancherel** counterpart `(1/(2*pi)) integral abs(F(1/2 + i t))**2 dt` (`c = 1/2` lies in the strip) | `Structural` | `Parseval` |
| 4 | request `d_symbol` | — | derivative GST differentiates the result expression in `a` (certificate 0: the strip does not depend on `a`, 10.1) | `Handoff` | `Quadrature` |

For `a = 2`, `s = 1.5 + 0.5i`: `symbol =` **0.3065438457 - 0.1412258675 i** (defining integral by Simpson in `u = ln x`: `0.3065438457 - 0.1412258675 i`, difference `1.2e-15`). `energy =` **0.4431134627**; the Plancherel side gives `0.4431134627` (`2e-15`); `integral e**(-a x**2) dx = F(1) = 0.6266570687 = (1/2) sqrt(pi/2)`. `d_symbol = -(s/(2a)) F =` **-0.1326071756 + 0.0146417196 i** (central difference of the numeric transform: same to `1.0e-10`). Convention `A`, type `Function`, space `L1` (also `L2` on `c = 1/2`), exactness `Symbolic`. The class summary marks `symbol` and `d_symbol` as symbolic in `a` with the **strip independent of `a`**; the guard `a > 0` becomes an `MT_STRIP` guard unless the `$param` range annotation proves it (strict mode raises `E16095` at plan time otherwise).

## 17.2 Example B: composite recognition with strip propagation (shift, scaling, sum)

`mellin(x**2 * exp(-3*x), x, s)`.

| id | flat line | class | note |
| :-: | :--- | :--- | :--- |
| 1 | `pow/2 V C2` | `X` | pure power `x**2` (factor) |
| 2 | `mul/2 C3 V` -> `A`; `neg/1`; `call:exp/1` | `E` | `exp(-3 x)`: scaling `a = 3` of the row `e**(-x)` |
| 3 | `mul/2 X E` | `Fpow` | **power-multiplication fusion**, verified: exponent constant |

Trail: `[Table: pass (composite), Linearity: pass, Power: applied (rule 58), Scaling: applied (rule 55 / row e**(-a*x)), Table: hit e**(-a*x), a = 3]`. Derivation: `M{e**(-3x)}(s) = 3**(-s) Gamma(s)` on `Re s > 0`; power multiplication `x**2`: `F(s + 2)` with the strip **shifted** to `Re s > -2`: `3**(-(s+2)) Gamma(s + 2)`. At `s = 1.2 + 0.7i`: closed form **0.0658142127 - 0.0041113645 i**, defining integral `0.0658142127 - 0.0041113645 i` (`3.7e-16`). **Sum with strip intersection**: `mellin(exp(-x) + 1/(1 + x), x, s)`: strips `(0, inf)` and `(0, 1)` **intersect** to `(0, 1)` (not `min` of centred half-widths); symbol `Gamma(s) + pi/sin(pi*s)`; at `s = 0.4 + 1.0i`: **0.4872719724 - 0.5538287896 i** (quadrature `0.4872719724 - 0.5538287896 i`, `7e-11`, tail truncation). **Argument power**: `mellin(1/(1 + x**2), x, s)` is `(1/2) pi/sin(pi*s/2)` with strip `(2*0, 2*1) = (0, 2)` (multiplication by `p = 2`, the row `1/(1 + x**p)`), which fixes the strip rule against the catalog wording of leaf 56 (5.4). Convention `A`, `Function`, `L1`, stamp `Quadrature` (design: 16 sample points strictly inside the strip; the single points above were run) plus `Symmetry`.

## 17.3 Example C: equality marker, failing marker, and a closed-form Mellin convolution

**Equality marker.** `conv_m(1/(1 + x), 1/(1 + x))` (`integrate(f(t)*g(x/t)/t, t, 0, inf)` with identical factors): `div/2 C1 A` -> `Rp`, `call:conv_m/2 Rp =`; the pattern `^call:conv_m/2 Rp =$` (no back-reference) selects the squared-symbol fusion (`F**2`) instead of a generic product, verify confirms hash-cons equality: symbol `(pi/sin(pi*s))**2`, strip `(0, 1) ∩ (0, 1) = (0, 1)`. The symbol is the catalog row `1/(1 + x)**2`'s *relative*: the closed form of the convolution is `ln(x)/(x - 1)` (leaf 209): at `x = 2`: `ln 2 = 0.6931471806`; the defining integral `integral dt/((1 + t)(t + x))` gives `0.6931471806` (`2.6e-14`).

**Failing marker.** `conv_m(exp(-x), 1/(1 + x))`: `call:conv_m/2 E Rp`: the marker is **false**, no squared leaf, no table key; rung 8: `F(s) G(s) = Gamma(s) * pi/sin(pi*s) = Gamma(s)**2 Gamma(1 - s)` on the **intersection** `(0, inf) ∩ (0, 1) = (0, 1)`. The function is `integral e**(-t)/(t + x) dt = e**x E_1(x)` (value `e E_1(1) = 0.5963473623` at `x = 1`). Check at `s = 1/2`: `Gamma(1/2)**3 = pi**(3/2) = 5.568328`; the quadrature of `integral x**(-1/2) e**x E_1(x) dx` over `u in [-30, 12]` gives `5.563351`, plus the analytic tails `0.004957` (upper, `2 e**(-6)`) and `0.000020` (lower, from `E_1(x) ~ -ln x - gamma_E`) = **5.568328** (agreement `< 1e-6`). No closed elementary form for `e**x E_1(x)` exists in the catalog: the plan type is `Function` with the **unified symbol** (7.5.1) kept for evaluation, and `ExactConst` at special `s`.

**Strip-dependent special case (the same symbol, two functions).** `mellin(log(1 + x), x, s)` and `mellin(log(1 + 1/x), x, s)` share the symbol `pi/(s*sin(pi*s))`: strips `(-1, 0)` and `(0, 1)`. At `s = -1/2` the first gives `pi/(-0.5 * sin(-pi/2)) = 2*pi` and the integral `integral x**(-3/2) ln(1 + x) dx = 6.28318529` (`1.8e-8`); at `s = 1/2` the second gives `2*pi` and `integral x**(-1/2) ln(1 + 1/x) dx = 6.28318529`. A reverse request on `pi/(s*sin(pi*s))` **without a line** is ambiguous: the planner takes the leftmost strip's center (`-1/2`, `ln(1 + x)`), records it, and in `strict` mode raises `E16095` (6.9).

## 17.4 Example D: `$eval` text: forward, reverse lookup with strip, two inversion routes

```vetra
$async $fn:"repl_mellin"(&MstAsyncService svc, u64 tc) -> Result[MstPlan, MstError] {
    $var: $handle[Result[MstPlan, MstError]] h <- svc.eval_plan("mellin(exp(-x**2/2), x, s)", MstWish::Both, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> plan -> verify, cached by canonical token hash
}
```

Tokens: `mellin IDENT`, `( OP`, `exp IDENT`, `( OP`, `- OP`, `x IDENT`, `** OP`, `2 NUMBER`, `/ OP`, `2 NUMBER`, `) OP`, ... The Pratt parser yields a `Cont1D` forward request on `exp(neg(div(pow(x, 2), 2)))`; the flat line `call:exp/1 neg(...)` hits the literal table leaf `e**(-x**2/2) -> 2**(s/2 - 1) Gamma(s/2)`, `Re s > 0`. At `s = 3`: `2**(1/2) Gamma(3/2) =` **1.2533141373** `= sqrt(pi/2)` (quadrature `1.2533141373`). Convention `A`, `Function`, `L1`, strip `Re s > 0`.

**Inverse, text `imellin(gamma(s)*gamma(2 - s), s, x, c = 1)`.** The symbol is a Gamma quotient (class `Y`); the reverse index with the strip class `two-sided` and the line `c = 1` finds the row `1/(1 + x)**2` (`Gamma(s) Gamma(2 - s) = (1 - s) pi/sin(pi*s)`, `0 < Re s < 2`) and, as a second candidate with an equal result, the family row `(1 + x)**(-a)` with `a = 2` (`Gamma(s) Gamma(a - s)/Gamma(a)`). Result `1/(1 + x)**2`. **Second route** (the stamp must not reuse the entry): residue sum. Poles of `Gamma(s)` at `s = -n` (left of `c = 1`, residue `(-1)**n/n! * Gamma(2 + n) x**n = (-1)**n (n + 1) x**n`): at `x = 1/2`, `sum_n (-1)**n (n + 1) 2**(-n) = 0.4444444444 = 1/(1.5)**2`; the **right** family (poles of `Gamma(2 - s)` at `s = 2 + n`) gives the series in `1/x` and at `x = 3`: `sum (-1)**n (n + 1) 3**(-n-2) = 0.0625 = 1/16` (convergence by the decision of 7.9: `Delta = 0`, `R = 1`, left for `x < 1`, right for `x > 1`). **Direct Bromwich route** on `Re s = 1` (`Gamma(1 + i t) Gamma(1 - i t) = pi t/sinh(pi t)`): at `x = 1/2` the line integral gives `0.4444444444` (`7e-15`). The three routes agree: the reverse-key uniqueness check passes. With `c = 5/2` (outside the strip, between the poles `s = 2` and `s = 3`) the planner returns the **continued** inverse (`Continued`, the pole `s = 2` crossed, term `x**(-2)` subtracted): `1/(1 + x)**2 - 1/x**2`, at `x = 2` the Bromwich integral gives `-0.1388888889 = 1/9 - 1/4`; `c = 3` lies **on** a pole and is `E16095`; in strict mode a line outside the strip without an explicit `Continued` permission is `E16095`.

## 17.5 Example E: asymptotic evaluation by residues, with order tracking, and Perron

| request | pole table / plan | result (all numbers *computed*) |
| :--- | :--- | :--- |
| `asymptotic(1/(exp(x) - 1), x, 0, order = 4)` | symbol `Gamma(s) zeta(s)`, strip `Re s > 1`; poles left of the strip: `s = 1` (residue `1`), `s = 0` (residue `zeta(0) = -1/2`), `s = -1` (residue `-zeta(-1) = 1/12` after the factor `(-1)**1/1!`), `s = -2` (none: `zeta(-2) = 0`), `s = -3` (`(-1)**3 zeta(-3)/3! = -1/720`) | `1/x - 1/2 + x/12 - x**3/720`; at `x = 0.1`: exact `9.508331945`, partial `9.508331944`, difference `3.306e-10` vs next term `x**5/30240 = 3.307e-10` |
| `asymptotic(sum_n exp(-n**2 x), x, 0)` | `Gamma(s) zeta(2 s)`: poles `s = 1/2` (res `sqrt(pi)/2`), `s = 0` (res `-1/2`); `zeta(-2k) = 0` kills the rest | `(1/2) sqrt(pi/x) - 1/2` + `O(e**(-pi**2/x))`; at `x = 0.05`: `3.463327298` both |
| `asymptotic(sum_k exp(-2**k x), x, 0)` (digital sum) | `Gamma(s)/(1 - 2**(-s))`: double pole `s = 0`, simple `s = -1, -2, ...`, **lattice** `s = 2 pi i m/ln 2` | `log2(1/x) + 1/2 - gamma_E/ln 2 + x - x**2/6 + x**3/42 + P(log2 x)`; at `x = 2**(-10)`: `9.66823023` vs sum `9.66822902` (difference `-1.2e-6`, bound `|P| <= 1.573e-6` from the first lattice pair) |
| `perron(euler_phi, x)` | `zeta(s - 1)/zeta(s) * x**s/s`: pole `s = 2` | `sum_(n <= N) phi(n) ~ 3 N**2/pi**2`: `N = 1000`: `304192` vs `303963.55` (relative `7.5e-4`) |
| `perron(divisor, x)` | `zeta(s)**2 x**s/s`: double pole `s = 1` | `N ln N + (2 gamma_E - 1) N`: `N = 10000`: `93668` vs `93647.72` (difference `20.28`, `O(N**(1/3))` with `N**(1/3) = 21.54`) |
| `mellin_value(x**3/(exp(x) - 1))` | `Gamma(4) zeta(4)`, `ExactConst` | `pi**4/15 = 6.493939402`; quadrature `6.493939402` |

Stamps: `Quadrature` against the function at sample `x`, plus the **second-route pole table** (the pole `s = 1` residue of `Gamma(s) zeta(s)` is `1` from the Gamma-quotient side and `lim 1/(e**x - 1) - 1/x + 1/2 -> 0` from the expansion side); the remainder is stated only when the converse-mapping decay `Gamma(s) zeta(s) = O(e**(-pi*abs(t)/2))` holds (it does, `vert_decay = -pi/2`); the **Perron** zero-sum terms stay `Formal`.

## 17.6 Example F: Mellin-Barnes, parameter unification and pole-family separation

`barnes(gamma(a + s)*gamma(b + s)*gamma(c - s)*gamma(d - s), s)` (the first Barnes lemma, leaf 323) with `(a, b, c, d) = (0.3, 0.5, 0.7, 0.9)`: unification gives `(m, n, p, q) = (2, 2, 2, 2)` (no denominator Gamma factors), `Delta = q - p = 0`; left family `s = -0.3 - k, -0.5 - k`, right family `s = 0.7 + k, 0.9 + k`; separating strip `(-0.3, 0.7)`, so `c = 0` works. The table identity gives `Gamma(1.0) Gamma(1.2) Gamma(1.2) Gamma(1.4)/Gamma(2.4) = 0.6021670282` and the line integral on `Re s = 0` gives `0.6021670282` (`7e-15`). Special case `a = b = c = d = 1/2`: `1.0000000000` (`(1/(2*pi)) integral (pi/cosh(pi t))**2 dt`). **Indentation**: `a = -0.3`: the left family contains `s = 0.3`; the line `Re s = 0` is **wrong** (`-0.95647694` instead of `2.88928349`); the planner moves to `c = 0.5` (separating strip `(0.3, 0.7)`) and the line gives `2.88928349` = formula, the difference between the two lines being exactly the crossed residue `3.84576043`. **Pinch**: `a = -0.5`, `c = 0.5`: the families of `Gamma(a + s)` (`s = 0.5 - k`) and `Gamma(c - s)` (`s = 0.5 + k'`) meet at `s = 0.5` (`a + c = 0`, a non-positive integer, i.e. `a_j - b_h = 1` in the Meijer notation): `E16095` (pinched contour), never a value. **Unification** of `K_0`: `Gamma(s/2)**2` with factor `2**(s-2)` unifies as `(1/2) G_(0,2)^(2,0)(x**2/4 | 0, 0)`, strip `Re s > 0`, and `integral K_0(x) x**(1/2) dx = 1.0618241` vs `2**(-1/2) Gamma(3/4)**2 = 1.0618241` (`2.5e-8`).

## 17.7 Example G: continuation, lines and payoffs; products of random variables

**One symbol, three lines.** `imellin(gamma(s), s, x, c = ...)` at `x = 0.7` (Bromwich line integrals): `c = 1/2`: `0.4965853038 = e**(-0.7)` (`StripValid`); `c = -1/2`: `-0.5034146962 = e**(-0.7) - 1` (`Continued`, crossed pole `s = 0`, subtracted term `1`); `c = -3/2`: `0.1965853038 = e**(-0.7) - 1 + 0.7` (`Continued`, poles `s = 0, -1`). Rightward: `imellin(pi/sin(pi*s), s, x, c = 3/2)` at `x = 2`: `-0.1666666667 = 1/(1 + 2) - 1/2`. **Rational symbol on three lines**: `F = 1/(s(s + 1))` (put/call payoff symbol, `K = 1`): `c = 1`: `(1 - x)**+` (`0.50000003` at `x = 1/2`), `c = -2`: `(x - 1)**+` (`1.0000001` at `x = 2`), `c = -1/2`: `-min(x, 1)` (`-0.49999999` at `x = 1/2`, `-1.0000000` at `x = 2`).

**Moments.** `Z = X Y`, `X, Y ~ Exp(1)` independent: `moment(X*Y)` = product of symbols `Gamma(s)**2`, strip `(0, inf)`, density `2 K_0(2 sqrt(z))` (the Mellin convolution; inverse by the Bessel-K row); `E[Z] = M(2) = 1` and `integral z * 2 K_0(2 sqrt z) dz = 1.0000000` (Simpson in `u = ln z`; `K_0(1) = 0.4210244382`). Ratio `X/Y`: `Gamma(s) Gamma(2 - s)`, strip `(0, 2)`, density `1/(1 + z)**2`. **Operators**: Hilbert operator symbol `pi/sin(pi*s)` on `Re s = 1/2`: `abs(m) = pi/cosh(pi t)`, norm `pi` (maximum `3.1415927` over `t in [-5, 5]`); Hardy `1/(1 - s)`: `max abs(1/(1/2 - i t)) = 2.0 = p/(p - 1)` for `p = 2`; the Hardy row `(1 - e**(-x))/x`: `Gamma(s)/(1 - s)` at `s = 1/2` is `3.5449077` (quadrature `3.5449077`, `1.7e-8`).

## 17.8 Example H: log-grid transform, sibling conversion and adjoints

`mellin_grid(exp(-x), c = 1, w = 0.7)` with the window `u in [-30, 4]`: conditions C1 (`c = 1` in `(0, inf)`), C2 (truncation `e**(-30) = 9.4e-14`), C3/C4 (analytic sector `pi/2`): the planner chooses `h` from the tolerance: `h = 0.35` gives error `1.6e-11` (`N = 98`), `h = 0.25` gives `6.7e-14` (`N = 137`, truncation-limited), against `Gamma(1 + 0.7i) = 0.6728253932 - 0.2028524365 i`; the aliasing sum predicts `1.034e-3` (`h = 1`, observed `1.025e-3`) and `7.75e-8` (`h = 0.5`, observed `6.38e-8`). **Sibling conversion**: the Fourier route `F_A{e**(-e**(-t)) e**(-t)}(0.7)` gives the same number; the unitary Plancherel check `integral e**(-2x) dx = 1/2` versus `(1/(2*pi)) integral abs(Gamma(1/2 + i t))**2 dt = 0.5000000000` (`4e-14`). **Adjoints** (10.1): `<M f, G> = 1.3406872247 = <f, M^* G>` (`1.5e-14`) for `f = e**(-x)`, `c = 1`, `G = e**(-t**2)`; the log-grid adjoint `1.5175503905` on both sides. **Mellin-Hankel** for `f = e**(-r**2/2)`: `M{H_0 f}(1) = 1.2533141373` both from `M{e**(-k**2/2)}` and from the reflection formula. **Cost**: for `K = 1024` output points the grid plan (`262 144` model units) beats repeated 400-node contours (`86 835 200`) by a factor `331`; for `K <= 3` direct contours win (`84 800` per point).

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16097` (region cap) |
| Stage B match | `O(region)` PHF probes (forward and reverse) + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16091`, `MstMatchError` |
| Stage C region | `O(region)` interval arithmetic + `O(s)` peer limit queries | region arrays, pole tables | per request | `E16092`, `E16095` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)`; property chain `O(wrapper depth)` | memo DAG | tasks per request, speculative races | `E16091`, `E16097`, `E16098` |
| Strip algebra | `O(1)` per wrapper | none | pure | `E16092` |
| Convention conversion | `O(result size)` symbolic substitution | none | memoised, pure | `E16094` |
| Unification | `O(g log g)` for `g` Gamma factors | normal form | single-flight per symbol | `E16091` |
| Continuation / pole table | `O(poles recorded)` (lattices count once) | pole table | per symbol, cached | `E16097` |
| Mellin-Barnes closing | `O(T)` residue terms for `T` converged terms | series state | per family | `E16095`, `E16098` |
| Log-grid execution | `5 N log2 N` flops + `O(N)` resample (radix-2 FFT) | `O(N)` | batch/independent sub-transform parallel | `E16097` |
| Contour quadrature | `K * M * (c_F + 12)` | `O(M)` | per node batch | `E16097` |
| Stage E verify | `O(n_points)` peer evaluations, or one different-route plan | stamp record | per result | `E16093` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16096` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `mellin_transform` / `inverse_mellin_transform` | Mathematica `MellinTransform` / `InverseMellinTransform` | Log-grid libraries (FFTLog-type) | **Vetra MST** |
| :--- | :--- | :--- | :--- | :--- |
| Strip of convergence | returned with the transform (a triple with a condition) | conditions in the result | n/a (the user chooses `c`) | **a typed first-class result with algebra over every wrapper (7.7, 8.1)** |
| Continuation across poles | not a separate typed result | not typed | n/a | **`Continued` with the pole table and the subtracted terms (7.8)** |
| Inverse and choice of line | the strip/line is an argument | explicit region | n/a | **one tree, reverse key including the strip (6.9); line is a request parameter** |
| Special functions | Gamma/hypergeometric Meijer rules | Meijer G / Fox H | n/a | **unification onto one Fox H normal form with pole-family separation (7.5.1, 7.9)** |
| Asymptotics by poles | not a request | `Asymptotic` via series of the transform | n/a | **first-class with order tracking and converse-mapping condition (7.10.1)** |
| Probability products / ratios | manual | `TransformedDistribution` | n/a | **moment functions with strips (7.14)** |
| Numerical transform | none | numerical integration | log grid + FFT, ringing offsets | **conditions C1-C6 with explicit aliasing/truncation bounds (7.12)** |
| Adjoint / gradient | n/a | n/a | n/a | **exact adjoint rules (10.1)** |
| Compile-time planning / caching | none | none | none | **phase 5.15, query-cached, EBR plans** |
| Peer engines | internal | internal | none | **typed async hand-offs (10)** |

This table characterises typical documented behaviour of other systems for orientation only; it is not a benchmark and the MST is a design.

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion.
2. **A Mellin result without a strip does not exist**: every `Function` result has a non-empty strip or the typed `Line`/`Regularised` form; `E16092` otherwise.
3. **Strips move**: shift (power multiplication), multiply (argument power), reflect (`1/x`, reflection formulas), intersect (sum, convolution), add (product); the TEC `min(strip_sigma)` rule is never used.
4. **Argument-power strips multiply** (`1/(1 + x**p)`: `(0, p)`), whatever the wording of the catalog says (5.4).
5. **The same symbol has several inverses**; the line is part of the request; the choice and the crossed poles are recorded.
6. **A continued result is not the transform of the original function**; stamps use the subtracted function; a pole is never evaluated (regular and principal part reported).
7. **Boundary of the strip**: points with `Re s = alpha` or `beta` are not in the region.
8. **Convention is never implicit**: kernel offset, reflection, normalisation and line travel with the result (7.2).
9. **Distributions in `x` give entire symbols; homogeneous powers give line distributions**, never functions.
10. **Mellin-Barnes contours must separate the pole families**; a pinch is an error, never a value; moving the line across a pole changes the value by the residue (17.6).
11. **Asymptotic expansions state their order and remainder exponent**, or are typed `Formal`.
12. **Sums are not multiplicative**: a `Moment` request for a sum is a Laplace/characteristic-function hand-off.
13. **Log-grid results state truncation and aliasing bounds**, are never `Symbolic`, and use only lines inside the strip.
14. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
15. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog round trip** | for every pair row with concrete constants and a line inside its strip, `M^(-1){M f}` returns `f` a.e. through a *different* route (table vs residue sum vs numeric contour); failures block the tree build |
| **Strip algebra** | each wrapper of 7.3 against the defining integral on random catalog signals: the predicted strip equals the measured abscissae of convergence (including `f(x**p)`, `x**a f`, `f(1/x)`, derivative, Hardy, convolution, product) |
| **Strip-key uniqueness** | the 10 shared-symbol groups of 6.9 resolve by strip; every reverse-key group has disjoint strips or equal results |
| **Convention algebra** | `A -> B -> C -> D -> A` is the identity on symbol and strip; the Fourier route of 10.6 equals the Mellin value in conventions A-D |
| **Property engine** | each rule of 7.3 on the 15 worked rows (P03.C06) and random signals; termination on adversarial wrapper stacks within `ladder_budget`; reflection never applied twice on a path |
| **Continuation** | for rows with known expansions: crossed poles, residues and subtracted terms against `Gamma`, `pi/sin`, `Gamma zeta` examples (including `e**(-x) - 1`, `e**(-x) - 1 + x`, `1/(e**x - 1) - 1/x + 1/2`) |
| **Special functions** | unification of all 41 `SPF` leaves to the normal form; Gauss-multiplication cases; pinch detection; Barnes lemmas 1, 2 and the beta integral as oracles |
| **Asymptotics** | the harmonic-sum, theta and digital-sum expansions (7.10.1) with the lattice bound; order and remainder statements; Perron main terms for `phi`, `d`, `Lambda` against exact arithmetic sums |
| **Distributions / Abel** | atoms, compact-support distributions, `x**a` line transforms, Abel limits of `sin`, `cos`, `J_nu` with the `eps -> 0` linear convergence |
| **Moments** | product/ratio/power rules against Monte-Carlo (deterministic seeds) and quadrature; tails from the rightmost pole; log-normal determinacy case |
| **Log-grid** | geometric convergence in `1/h` for analytic `g`, aliasing sum predicts the error, truncation floor; Mellin convolution by FFT against direct quadrature; scale-invariance stamp |
| **Adjoint** | `<A x, y> = <x, A^* y>` for every operator of 10.1 (continuous, log-grid, multiplier), finite-difference check of parametric symbols |
| **n-D / Fourier-Mellin** | separable products against 1-D results; radial reduction against the Hankel peer; dilation/rotation invariance |
| **Hand-offs** | each peer request/reply round trip is deterministic; a missed deadline skips an optional rung and raises `E16098` for a mandatory one; a peer SHA change invalidates exactly the dependent plans; cycle guard depth 2 with the IST |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly |
| **Async ordering / determinism** | results independent of completion order; speculative races by the fixed rule of 12.6; log-grid plans bit-reproducible |
| **Incrementality** | editing one function invalidates only its MST/summary/plan/code; a rule patch invalidates only dependents; a default-convention or default-line change invalidates all keyed plans |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Backprop engine (adjoint consumer): [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)
- Rule catalog and container: [`mellin-transforms.md`](./mellin-transforms.md), [`mellin-tree-container.md`](./mellin-tree-container.md)
- TEC owner and sibling transform engines: [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) (TEC sections 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0), [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`gradient-tree-container.md`](../../calculus/grad/gradient-tree-container.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)
- Peer catalogs: [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md), [`limits.md`](../../calculus/limits/limits.md), [`series.md`](../../math/series/series.md), [`sequences.md`](../../math/sequences/sequences.md), [`residues.md`](../../calculus/residues/residues.md), [`functional-approx.md`](../../math/functional-approx/functional-approx.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`laplace-transforms.md`](../laplacian/laplace-transforms.md), [`z-transforms.md`](../z-tranform/z-transforms.md), [`hankel-transforms.md`](../hankel-transform/hankel-transforms.md)
- Peer shadow-tree engines and their compile phases / opcode blocks (all **PENDING CONVENTION**): derivative GST 5.5 (`0x70..0x7F`), integral 5.6 (`0x80..0x8F`), limits 5.7 (`0x90..0x9F`), series 5.8 (`0xA0..0xAF`), residues 5.9 (`0xB0..0xBF`), partial fractions 5.10 (`0xC0..0xCF`), sequences 5.11 (`0xD0..0xDF`), Fourier + inverse 5.12 (`0xE0..0xEF`), Laplace + inverse 5.13 (`0xF0..0xFF`), Z + inverse 5.14 (`0x0100..0x010F`), **Mellin 5.15 (`0x0110..0x011F`, this document)**, Hankel 5.16 (`0x0120..0x012F`), functional approximation 5.17 (`0x0130..0x013F`): [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)

## 18.6 Open items

1. **Mismatches with the core's instantiation row (FST 3.2)**, to be reconciled: (a) TEC 8.1 combines regions by `min(strip_sigma)`; for Mellin the strip is not centred and shifts/scales/reflects, so the MST tracks `(alpha, beta)` and derives `strip_sigma` (3.3); (b) `TecConvention (ca, cb)` cannot express the kernel offset (`E[X**s]` form) or the unitary line, hence `MelConventionExt`; (c) "adjoint = transposed kernel" is the bilinear statement; the Hermitian adjoint needs the weights `x**(2c-1)` and the factor `2*pi` (10.1); (d) `TecSpace::Tempered` is unused and **continuation is an attribute, not a space**; (e) the discrete analogue is the log-grid DFT as well as Dirichlet series; (f) the Mellin tree has **one** root subtree (no inverse catalog), so the forward/inverse consistency checks of TEC 8.4 run on one tree with a strip-aware reverse key.
2. **Catalog defect candidate**: leaf 56 states the strip of `f(x**p)` as "divided by `p`", leaf 72 and the pair rows say "scales by `p`"; the engine uses multiplication (the rows `1/(1 + x**p)`, `(0, p)`); the catalog is not modified here.
3. **Request spellings** (`mellin`, `imellin`, `$mt`), the `MstConfig.convention` field and the attribute `@mt_rule` are not in the convention documents (PENDING CONVENTION); likewise the **error registry row** for `E16091..E16098`, the **opcode block** `0x0110..0x011F` and the **phase number** 5.15, the contour code 6 (`Barnes`) of `ResidueRequest`, the bank `0x0018`.
4. **Permanent id map** (`mellin-id-map.md`, `mellin-regex*.csv`) is specified (6.8) but not generated.
5. **Chapter/group routes** (5.4) and the heuristic strip/marker counts are textual; the counts will move when the generator learns more idioms (87 rows state no strip).
6. **Not in the catalog, used as optional engineering**: FFTLog low-ringing offsets; the radius `R` of the left/right closing for `Delta = 0` with Fox H parameters (derived from Stirling, checked only for Meijer G); pole-lattice error models beyond the first lattice pair.
7. **Perron zero sums and non-meromorphic continuation** (natural boundaries, essential singularities) are `Formal` or refused; no closed-form claim.
8. **Mellin-Barnes with multiple integrals** (Appell, Horn, Lauricella; leaves 369, `ContND`) is recognised and bound but evaluated only numerically.
9. **TEC contract with the sibling engines**: the instantiation table is a design intent and must be reconciled with the final text of the other sibling documents written concurrently.
10. **Cost constants** (`c_F = 200`, budgets, grid limits) are design targets to be tuned by the benchmark plan; offline measured tuning is not defined.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `mellin-transforms.md`, 444 lines by the helper (443 newline-terminated), SHA-256 `3df06f011fcc12af1eab40669b2c8a445166fb3a2a5ec11ff6ee6725c7f890b7` (identical to the container's coverage proof) |
| Container (for the automaton key) | `mellin-tree-container.md`, 599 lines, SHA-256 `6c0dc6605779ea609f1b9141a95c84ceb6168dfc86c318b7199530aa4d36178d` |
| Catalog leaves | 371 = 264 rows + 107 rules; 5 parts, 13 chapters, 24 groups; helper anomalies 0; pipe-lines 295 = 264 rows + 17 group rows + 7 headers + 7 separators |
| Route totals (5.4) | `TBL` 92, `SPF` 41, `VAL` 30, `PRB` 26, `OPR` 25, `MBA` 24, `DIR` 22, `DEF` 18, `NTH` 18, `SCI` 16, `REL` 14, `ASY` 12, `NUM` 11, `OPS` 7, `DST` 6, `ZRG` 5, `CNT` 4 (sum 371) |
| Rule leaves (by route) | 107: `OPR` 25, `NTH` 15, `DEF` 16, `NUM` 11, `REL` 9, `MBA` 6, `DST` 6, `ZRG` 5, `CNT` 4, `TBL` 4, `ASY` 3, `SPF` 2, `PRB` 1 |
| Key collisions | forward container keys: 371 distinct (0 shared); reverse keys over 264 rows (symbol text with the strip clause removed): 252 distinct, 10 shared texts, 12 extra rows, all disambiguated by strip or equal results |
| Strip texts (264 rows, heuristic) | left-bounded 85, two-sided 73, right-bounded 14, entire 5, none stated 87 |
| Text markers (leaves, heuristic) | `Gamma(` 199, `zeta/eta/beta` 73, `sin(pi*/cos(pi*` 48, contour-integral form 27, Bessel/Struve/Airy 27, Meijer/Fox 15, Dirichlet/Lerch/Hurwitz 13, hypergeometric 8 |
| `RegexSet` capacity check | 264 pair rows vs `max_set_patterns` 4096 -> 1 shard; 107 rule leaves structural |
| Permanent-id plan | bank `0x0018` (proposed), 13 blocks `0x00..0x0C`, no wide chapter |
| Parser | `regen.parse` helper (read-only import) for the catalog; route assignment (explicit ordinal lists), reverse-key and strip scripts in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3, no third-party libraries (Lanczos complex Gamma, Simpson in `ln x`, Bromwich line integrals, trapezoid log-grid sums, exact integer sums); results quoted in sections 7, 10 and 17 |

The route classification, the strip-text counts and the marker counts are **heuristic text classifications**, not semantic proofs; they exist to make the automatic-versus-bound split explicit and reproducible. Regenerate this record whenever the catalog changes (the SHA-256 values are embedded above).
