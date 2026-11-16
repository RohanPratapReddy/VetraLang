# HANKEL SHADOW TREE (`HST`) — AST-ALIGNED HANKEL / FOURIER-BESSEL TRAVERSAL, ORDER-AND-CONVENTION-AWARE REGEX-DRIVEN PAIR MATCHING, BESSEL-OPERATOR / RADIAL-FOURIER / MELLIN-MULTIPLIER PLANNING, DISCRETE-HANKEL ALGORITHM SELECTION AND ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Hankel Shadow Tree (HST)**. It is the Hankel-transform analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST"), a sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST"), of the Fourier Shadow Tree ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md), "FST") and of the Mellin Shadow Tree ([`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), "MST"), whose section numbering (1-19) and conventions are kept. The HST is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`HstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a Hankel transform of order `nu` can be requested (the transform of a radial profile; the radial or angular-harmonic reduction of an n-D Fourier transform; the Bessel-operator multiplier of an axisymmetric PDE; a Fourier-Bessel / Dini / finite-Hankel series on a disc; a quasi-discrete, FFTLog or Ogata numerical transform; the related index transforms), **matches** each expression against the **single frozen Hankel catalog tree** ([`hankel-tree-container.md`](./hankel-tree-container.md), 330 leaves of [`hankel-transforms.md`](./hankel-transforms.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a technique ladder (table pair, linearity, scaling, Bessel-operator and order-shift rules, the self-reciprocal involution, radial-Fourier and Abel routes, special-function unification, finite series, Mellin-Barnes with asymptotics, numerical quadrature / log-grid / discrete-Hankel methods with the method choice delegated to the functional-approximation tree) and produces **transform plans** whose every result carries an **order**, a **weighting convention**, a **region of validity**, an **exactness class** and a **verification stamp**.
- **NOTE**: The engine instantiates the **Transform-Engine Core (TEC)** that the Fourier engine specifies once (sections marked `[TEC]` in [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md): 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0). **This document references the core by section number instead of restating it** ("TEC 7.3" = section 7.3 of the Fourier engine) and gives only the **Hankel instantiation row** (3.3 below): its convention registry (7.2 here), its property wrappers, **order tracking** and region/window arithmetic (7.3, 7.7, 8.1), its inversion ladder (7.10, essentially the self-reciprocal involution), its discrete and numerical algorithms (7.11-7.13) and its adjoint rule with exact weights (10.1). The **Hankel-specific layer** is: order tracking and validity (7.1, 7.7), the radial-Fourier equivalence with exact scaling and the hand-off to the FST (7.2, 7.12, 10.8), the relation to Mellin by the log change of variable and the Mellin-multiplier form (7.10, 10.6), self-reciprocal functions (7.3), the Bessel-operator and order-shift rules (7.3), the **absence of a simple convolution theorem** (7.5), special-function parameter unification (7.5.1), the quasi-discrete / Ogata / FFTLog / oscillatory-quadrature numerics (7.11-7.13) and the cylindrical/spherical PDE hand-off notes (10.9).
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing the catalog and the container (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (Simpson quadrature with series / Hankel-asymptotic Bessel functions, a Lanczos complex Gamma function, Newton iteration for Bessel zeros, exact-form identities, a quasi-discrete matrix and an Ogata sum); **nothing in this specification was compiled or run** beyond those checks.
- **NOTE**: The route columns of 5.4 (`TBL`, `SPF`, `RFE`, ...) are a **chapter/group-level classification** of catalog entries (with *computed* counts), not a semantic proof (same status as the `class` column of the GST and the routes of the FST and MST). Soundness never rests on them: every closed form is stamped (8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 481 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `9a8c8b9559c5...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::signals`, `$std::advmath` and `$std::math`. Somewhere a **Hankel transform** is requested: `hankel(f, r, k, order=nu)` of a radial profile, the radial 2-D/3-D/n-D Fourier transform of a function of `hypot(x, y)` or `norm(x)`, the transform of one angular harmonic `f(r)*exp(i*n*theta)`, an axisymmetric PDE step (`hankel -> multiply by exp(-alpha*k**2*t) -> ihankel`), a Fourier-Bessel expansion on a disc, a numerical transform of sampled data on a radial grid. Evaluating that dynamically (a general-purpose symbolic integrator, or a default quadrature of an oscillatory Bessel integral at every use) costs search time at run time, repeats symbolic work, silently mixes **normalisations and orders**, and returns numbers without a convergence statement. A **compile-time shadow tree** does the matching, order and convention alignment, rule rewriting and algorithm selection *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a closed-form transform with its order, convention and region, a series, or a numerical program (algorithm, grid, error bound).

The defining differences from the Fourier, Laplace and Mellin engines:
1. **An order `nu` is part of every request and every result.** The same radial function has a different transform at every order (`e**(-a*r**2)` has `(1/(2*a))*e**(-k**2/(4*a))` at `nu = 0` and a Bessel-`I` combination at `nu = 1`). Results of different orders are never added; order-shift rules (7.3) change `nu` by 1; validity depends on `nu` (`nu > -1` for the transform, `nu >= -1/2` for the inversion theorem, 7.1). The engine therefore tracks **order** (`HanOrder`, 3.2) the way the MST tracks a strip.
2. **The kernel is real, the measure is weighted, and the transform is its own inverse.** `H_nu{f}(k) = integral f(r) J_nu(k*r) r dr` and `H_nu**2 = I` on `L2(r dr)` (rule 36): the inverse subtree does not exist; the inverse is **the forward engine applied once more, with the convention constants of 7.2** (self-reciprocal ladder, 7.10). The **weighting convention** (`r dr` symmetric versus `sqrt(k*r) dr` asymmetric, rule 38) and the **normalisation** (standard, cycles, 2-D angular, general) are first-class (7.2).
3. **n-D radial Fourier transforms are Hankel transforms**, with exact scaling: `F_n{f}(k) = (2*pi)**(n/2) k**(1 - n/2) H_(n/2-1){r**(n/2-1) f}(k)` (rules 3, 44). The HST owns the radial case; the FST hands it over (FST 7.12) and the HST hands half-integer orders `+-1/2` (sine / cosine transforms) and the Abel route back (7.12).
4. **There is no simple convolution theorem.** The product `F_nu G_nu` is the transform of a *Hankel convolution* built on the Delsarte generalised translation (rules 65-67), which is an ordinary convolution only for `nu = 0` (2-D radial convolution, rule 9, 68) and for `nu = +-1/2` (sine / cosine); the engine says so explicitly (7.5, error `E16102` when no diagonal form exists) instead of inventing a product rule.
5. **The Hankel transform diagonalises the Bessel operator**: `H_nu{f'' + f'/r - nu**2 f/r**2} = -k**2 F_nu` (rule 6, 62), the single most used property in cylindrical problems (PDE hand-off, 10.9), with exact boundary-term conditions (7.3).
6. **Numerics are an algorithm-selection problem with oscillatory kernels**: quasi-discrete Hankel with Bessel zeros as nodes, Ogata double-exponential quadrature, FFTLog with Hamilton's conditions, Longman / Levin / Filon, Abel-FFT, direct quadrature (7.11-7.13). The method choice is delegated to the functional-approximation tree (10.7).

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong transform** | every closed form is stamped by round trip (involution), Parseval (Plancherel), self-reciprocity, pairing or independent quadrature before publish; order, convention, region and exactness travel with it (7.2, 7.7, 8.4) |
| 2 | **Order-correct** | order tracked on every node, validity windows (`nu > -1`, `nu >= -1/2`), order-shift rules change it by exactly 1, mixed-order sums are `E16102` (7.1, 7.3) |
| 3 | **Convention-correct** | one registry with automatic exact conversion between Hankel-native conventions and the n-D Fourier conventions of FST 7.2; no silent `2*pi` (7.2) |
| 4 | **Fast** | exact `O(1)` perfect-hash lookup first; regex only for fusion/family/text patterns; cost-ordered ladder; Bessel-zero tables and QDHT matrices cached by `(nu, N, R)` (6, 7, 9) |
| 5 | **Low compute** | hash-consed CSE of radial profiles, memoised transform DAG, Bessel-operator multiplier chains fused into one multiply, shared Gamma-quotient tables (9) |
| 6 | **Honest numerics** | every numerical result states method, nodes, truncation / aliasing / ringing bound and whether the bound is rigorous (7.11-7.14) |
| 7 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 8 | **Exhaustive** | every transform-requesting construct class in 5.1 is handled; every one of the 13 chapters (6 parts, 25 groups, 330 leaves) is bound in 5.4 |
| 9 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16101..E16108`; budgets on every search loop (7.1 termination guard) |
| 10 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic seeds for sample points, no completion-order dependence, bit-reproducible discrete plans (12.6) |

## 1.3 Where the HST sits

New compile phase **5.16 "Hankel Shadow"** (**PENDING CONVENTION**: phase number from the cross-engine allocation) after *borrow / lifetime checking* (phase 5) and before *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, shapes, constants, grid lengths and the order of a request known) and runs again after monomorphization for generic functions (one HST per instantiation, like VIR). It **needs the derivative GST** (the Bessel operator, `f'`, the derivative-shift recurrences, parameter derivatives) and the other peers of section 10, and is *needed by* the GST in one direction: the **adjoint rules** of 10.1 (the gradient of a Hankel output is the Hankel transform of the cotangent with exact scaling and weights).

| # | Phase (compilation-engine section 1.4) | HST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types, constants, grid lengths `N`, `$const` values, parameter ranges, the order `nu` of a request |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields or radial buffers read by a transform) |
| 5.5 | Gradient Shadow (GST) | peer: derivative and adjoint plans |
| 5.6 | Integral Shadow (IST) | peer: defining integrals (Weber-Schafheitlin, Sonine, Lipschitz-Hankel), Hankel-type integral requests |
| 5.7 / 5.8 / 5.9 / 5.10 / 5.11 | Limits / Series / Residues / Partial-fractions / Sequences shadows | peers (10.3-10.5) |
| 5.12 | Fourier Shadow (FST) | sibling: n-D radial reduction, sine/cosine transforms of order `+-1/2`, Abel route |
| 5.13 / 5.14 / 5.15 | Laplace / Z / Mellin shadows | siblings on the shared TEC (10.8, 10.6) |
| **5.16** | **Hankel Shadow (this spec)** | **build HST, match pairs, align order and convention, rewrite properties, plan discrete / numerical transforms, verify** |
| 5.17 | Functional-approximation tree | peer: method choice and error control for quadrature, log-grid and discrete transforms |
| 6 | Decorator/macro expansion, monomorphization | re-key HST per instantiation |
| 7 | VIR construction | consumes the plan: emits `hk.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted closed forms and kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `HK_*` ops (opcode block `0x0120..0x012F`, 12.5) and discrete-Hankel / log-grid kernels |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    HST["Hankel Shadow Tree<br/>(SoA, same ids)"]
    HT["Hankel tree<br/>(330 leaves, PHF + involution reverse index)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Technique ladder<br/>(plan + cost model + order + conventions)"]
    PEERS["Peer engines<br/>deriv GST / IST / limits / series / residue / PF / func-approx / Fourier / Mellin / Laplace"]
    PLAN["HstPlan<br/>(closed form + order + convention + region + stamp, or discrete / numeric program)"]
    VIR["VIR hk.* / Tier-1..3 JIT"]

    SRC --> AST --> HST
    HT <--> HST
    RX <--> HST
    HST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "HST" adds on top of existing pieces

| Existing piece | What it already provides | What the HST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel Hankel-oriented annotation tree (request kind, order, weighting convention, space, window, radial-variable detection) |
| Hankel Tree (container) | rule lookup by head/shape, rule programs, lifecycle FSM, `.vhnk` format | the **traversal that asks the right question for every node**, the order and convention registry, the property rewrite engine with order tracking, composite recognition, special-function unification, discrete / numerical planning, inversion by the involution, cross-engine hand-offs, verification |
| Derivative GST | derivative and adjoint plans | the Bessel operator `Delta_nu` and the derivative-shift pairs as first-class rewrites, **exact weighted adjoint rules** for transform outputs |
| Integral Shadow Tree | defining integrals | the HST answers the IST's `TransformRequest` kind 5 ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) and calls the IST for the defining integral on a table miss |
| Fourier / Mellin engines | n-D transforms, sine/cosine; strips and Mellin-Barnes | the radial reduction both ways (7.12) and the Mellin-multiplier form with exact strip mapping (10.6) |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **radial-profile pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **HST** | Hankel Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *profile-region* node |
| **TEC** | Transform-Engine Core: the convention / property / pair / composite / distribution / region / stamp layer shared with the Fourier, Laplace, Z, Mellin engines |
| **Request** | A node asking for a transform: kind (3.1), direction (`Forward`/`Inverse`, the same engine), order `nu`, dimension `n` for radial Fourier requests, convention, wish (`Symbolic`, `Numeric`, `Both`), tolerance |
| **Profile region** | The sub-DAG below a request: all nodes that depend on the radial variable `r` (or on `k` for an inverse request). Only region nodes get an `HstNodeHot` record |
| **Order (`HanOrder`)** | The Bessel order `nu` of the kernel `J_nu`: integer, half-integer, real or complex; valid for the transform when `Re nu > -1`, for the inversion theorem when `nu >= -1/2` |
| **Weighting convention** | Symmetric (`r dr`, `k dk`, catalog default) or asymmetric (`dr`, `sqrt(k*r)` kernel, unitary on `L2(dr)`) |
| **Radial Fourier request** | The n-D Fourier transform of `g(abs(x))`, reduced to order `n/2 - 1` with weight `r**(n/2-1)` (7.12) |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `V/C/L/Q/G/...`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (scaled, weighted, Bessel-factor, sum, product with a window) as one catalog leaf or one property chain |
| **Property chain** | A sequence of peeled wrappers (scale, `r**p` weight, Bessel operator, derivative, ...) around a table pair; a rewrite derivation with a termination measure (7.3) |
| **Pair** | A profile/transform equation `f(r) <-> F_nu(k)` stored as a catalog row; forward lookup keys the left side, the **involution reverse lookup** keys the right side at the same order (6.9) |
| **Window** | The interval of exponents `mu` for which the power `r**(mu-1)` is transformable at the given order, `-nu - 1 < Re mu < 1/2` (rule row 15), and the generalisation to `f` with known small-r / large-r exponents (3.2, 7.7) |
| **Result type / Space / Stamp** | `TecValueType`, `TecSpace`, `TecStampKind` of TEC 3.1 (the Hankel meaning of the spaces is in 3.3) |
| **Exactness (`HstExact`)** | `Symbolic`, `ExactConst`, `Float` with a stated error bound |
| **Technique ladder** | Fixed cost-ordered list of techniques (7.1); each rung either returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`HstPlan`)** | Execution-ready description: closed-form program or discrete / numeric program, order, convention, type, region, exactness, stamp |
| **Summary (`FunctionHstSummary`)** | Interprocedural abstraction of a function used as a profile or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `HST` annotation arrays, (2) `FunctionHstSummary`, (3) one `HstPlan` per request, (4) emitted code (VIR / bytecode / discrete-Hankel and log-grid kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: HstDir : u8 { Forward = 0, Inverse = 1 }                    # one tree, one engine: Inverse is the involution with the inverse constants of 7.2

$enum: HstReqKind : u8 {
    None = 0, Cont1D = 1,                                          # H_nu{f}(k), order fixed (rules 0, 34)
    RadialND = 2,                                                  # n-D (and 2-D / 3-D) radial Fourier transform: order n/2 - 1, weight r**(n/2-1) (rules 2, 3, 40, 44; rows 129-144)
    Harmonic = 3,                                                  # f(r)*e**(i*n*theta) in 2-D, f(r)*Y_l in R**d (rules 42, 43): order l + d/2 - 1
    Abel = 4,                                                      # Abel / projection-slice route H_0 = (1/(2*pi)) F_1 o A (rules 46-49)
    BesselOp = 5,                                                  # Bessel-operator multiplier, fractional Laplacian, Riesz, radial Laplacian in R**d (rules 6, 62-64)
    Series = 6,                                                    # Fourier-Bessel / Dini / finite Hankel on [0, R] (rules 27, 200-206, rows 238-244)
    Dht = 7,                                                       # QDHT / Baddour-Chouinard matrix transform on a Bessel-zero grid (rules 28, 207, 208, 218)
    LogGrid = 8,                                                   # FFTLog / Siegman / Talman on a geometric grid (rules 210-213)
    Oscillatory = 9,                                               # pointwise integral by Ogata / Longman / Levin / Filon / contour rotation (rules 214-217)
    PdeAxi = 10,                                                   # axisymmetric PDE in Hankel space (rules 25, 245-261, rows 29, 30, 292-302)
    IndexTransform = 11,                                           # Hankel-Clifford, Kontorovich-Lebedev, Mehler-Fock, Weber, Meijer, modified kernels (rules 221-233)
    Moment = 12,                                                   # small-k moments, large-k asymptotics from small-r behaviour (rules 56-58)
    Property = 13                                                  # stand-alone theorem request (Parseval, Plancherel, closure, Weber-Schafheitlin integral)
}

$enum: HstNodeKind : u8 {
    Constant   = 0,   # no dependence on r (or k for an inverse request): factors out (linearity)
    Signal     = 1,   # depends on r
    Parameter  = 2,   # depends on a $param field / requested parameter, not on r
    PiecewiseF = 3,   # H(a - r), annulus, ternary, floor, abs: recognised as W-class or split at breakpoints
    Discrete   = 4,   # radial samples f(r_m) on a grid, or a Fourier-Bessel coefficient array (DHT path)
    Distribution = 5, # radial delta delta(r - r0)/r, J_nu(a*r) (spectral ring delta(k - a)/k), delta at origin
    PowerLaw   = 6,   # pure power r**(mu-1): window instead of a function (7.6)
    Opaque     = 7    # foreign / unknown callee without summary: needs @hk_rule or numeric fallback
}

$enum: HstMatchSource : u8 {
    None = 0, PhfExact = 1, PhfReverse = 2, RegexFusion = 3, RegexText = 4, NamedClass = 5, Structural = 6, UserRule = 7,
    Handoff = 8,          # result came from a peer engine (Fourier, Mellin, residue, series, limits, integral)
    Numeric = 9           # discrete / quadrature / log-grid program, flagged
}

$enum: HstTechnique : u8 {                       # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, AffineArg = 2, Operator = 3, Weight = 4, ProductConv = 5, SelfRecip = 6, Radial = 7,
    Special = 8, Series = 9, Distribution = 10, Mellin = 11, Sibling = 12, Integral = 13, Asymptotic = 14,
    Quadrature = 15, LogGrid = 16, Numeric = 17, None = 255
}

$enum: HstExact : u8 { Symbolic = 0, ExactConst = 1, Float = 2 }
$enum: HstWish : u8 { Symbolic = 0, Numeric = 1, Both = 2 }
$enum: HstOrderKind : u8 { Integer = 0, HalfInteger = 1, Real = 2, Complex = 3, Symbolic = 4 }          # Symbolic: a $param order, validity guard attached
$enum: HstConvKind : u8 { Standard = 0, Asymmetric = 1, Cycles = 2, Radial2D = 3, RadialND = 4, General = 5 }   # catalog labels H-A .. H-E (7.2)
$enum: HstAlgo : u8 {                            # discrete / numerical method family, 7.11-7.13
    Direct = 0, Qdht = 1, Dht = 2, Ogata = 3, Longman = 4, Levin = 5, Filon = 6, ContourRot = 7, FftLog = 8, Siegman = 9,
    Talman = 10, AbelFft = 11, FastMultipole = 12, GaussLegendre = 13, FourierBessel = 14
}

$enum: HstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, Real = 16, Positive = 32, Monotone = 64, CompactSupport = 128,
    Radial = 256, Oscillatory = 512, FromText = 1024, HasSingular = 2048, Eigen = 4096, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: HstNodeHot {
    u32 rule;            # tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # HstNodeKind
    u8  match_source;    # HstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # HstFlag bitset
    u8  technique;       # HstTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: HstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 base_node;       # catalog-function node under a property chain (the matched pair)
    u32 chain_head;      # first wrapper of the property chain (7.3)
    u16 guard_note;      # DomainGuard id from the tree, if any
    str note;            # human-readable match/ladder trace (--emit=hk-trace only)
}
```

## 3.1 The TEC types as used by the HST

The HST uses the TEC types **unchanged** ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) 3.1): `TecSpace`, `TecValueType`, `TecStampKind`, `TecConvention`, `TecRegion`, `TecStamp`, `TecResult`, `FstStep` (renamed `HstStep` in this document, same layout). The Hankel meaning of their *fields* is the table of 3.3; the data that do not fit a TEC field travel in the **Hankel extensions** of 3.2, attached to each `TecResult` by `result_slot`. **Adequacy of the core** (the question of the assignment): as written, the TEC is adequate for the pair lookup, the property rewrite system with its termination argument, the stamps, the cost units and the hand-off protocol, and for the **scalar region `strip_sigma` including its `min` combination** (3.3: the Hankel region in `k` is an even, centred analyticity strip, so the Mellin objection to `min(strip_sigma)` does **not** arise). It is **not sufficient alone** for four things, each added as an extension record and listed in 18.6: the **order** (a second scalar with its own algebra), the **power-law window / r-side exponents** (the Mellin-strip analogue on the signal side), the **weighting convention** (symmetric versus asymmetric, radial dimension) and the **weighted Hermitian adjoint** (the core row says "self-adjoint in `L2(r dr)`", true only for the unitary conventions).

## 3.2 Hankel extensions: order, window, convention weight, r-side exponents

```vetra
$struct: HanOrder {            # the order of a request / result; TEC has no slot for it
    f64 re; f64 im;            # nu (im = 0 for the normal cases)
    u8  kind;                  # HstOrderKind
    u8  transform_ok;          # 1: Re nu > -1 (the kernel J_nu(k*r)*r**(nu+1) is locally integrable at 0 for all admissible f; rule 34)
    u8  inversion_ok;          # 1: nu >= -1/2 (Hankel's repeated integral, rule 35; Plancherel needs nu > -1, rule 36)
    u32 guard;                 # predicate node for a symbolic order (Re nu > -1 and so on), 0 if numeric
}

$struct: HanWindow {           # power-law transformability window: r**(mu-1) at order nu is transformable iff lo < Re mu < hi (Abel sense at the upper end)
    f64 mu_lo; f64 mu_hi;      # default (-nu - 1, 1/2) for the pure power; shrinks / shifts through the algebra of 8.1
    u8  open_lo; u8 open_hi;   # 1 = open (normal)
    u8  kind;                  # 0 None, 1 Pure power, 2 Truncated, 3 Whole line (regularised: transform supported at k = 0)
}

$struct: HanRegionExt {        # attached to every TecResult of the HST
    HanOrder order;
    f64 alpha_r0;              # f = O(r**alpha_r0) at r -> 0+ : transformable iff alpha_r0 > -nu - 2 (limits hand-off)
    f64 beta_rinf;             # f = O(r**(-beta_rinf)) at r -> inf: L1(r dr) iff beta > 2, absolutely convergent against J_nu iff beta > 3/2, conditionally (monotone / oscillatory) iff beta > 1/2
    u8  conv;                  # 0 L1(r dr), 1 absolute, 2 conditional, 3 Abel (regularised), 4 L2(r dr) only
    HanWindow window;          # for PowerLaw nodes and the continued power rows (7.6)
    f64 decay_k;               # |F_nu(k)| = O(k**(-decay_k)) from the small-r expansion (rule 57; 7.10.1)
    f64 smooth_f;              # smoothness at r = 0 in the sense of rule 58 (power r**(nu + 2j) terms are 'smooth', give no k-tail)
    f64 r_lo; f64 r_hi;        # support hull of f in [0, inf) (compact support gives F_nu(k)*k**(-nu) entire of exponential type)
    u8  eigen;                 # 0 not known, +1 / -1 / 2: H_nu f = f, = -f (Laguerre-Gauss eigenfunctions, rule 53), = lambda f
    u8  abel;                  # 1: defined only in the Abel / regularised sense (r**(-1/2) at nu = 1/2, (r**2 + a**2)**(-1/2), sin(a*r)/r, rows 20, 22, 23)
}

$struct: HanConventionExt {    # carried next to TecConvention (7.2): what (ca, cb) cannot express
    u8  weight;                # 0 symmetric r dr / k dk; 1 asymmetric sqrt(k*r) dr (unitary on L2(dr), rule 38): G = sqrt(k) F, g = sqrt(r) f
    u8  radial_dim;            # 0 pure Hankel; n >= 1: the result is the n-D Fourier transform of a radial function in Fourier convention (fourier_ca, fourier_cb)
    i8  fourier_ca;            # FST convention of the n-D transform (TecConvention.ca of the FST registry)
    f64 fourier_cb;            # FST kernel scale/sign
    u8  pre_r_power;           # 1: the profile is pre-multiplied by r**(n/2 - 1) (radial reduction), 0: not
    u8  conv_kind;             # HstConvKind
}

$struct: HstPlan {
    u64 plan_hash;                  # content hash of (def, request, order, wish, tol, convention, rules_sha, O-level)
    u8  dir;                        # HstDir
    u8  req_kind;                   # HstReqKind
    u32 n_results;
    $arr[TecResult] results;        # post-order; the last one answers the request
    $arr[HanRegionExt] han;         # one per result (parallel array)
    $arr[HstDhtPlan] dht;           # one per discrete / numeric sub-request (7.11-7.13)
    u64 cost_estimate;              # model units (9.2, TEC 9.4)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: HstDhtPlan {               # attached to Dht / LogGrid / Oscillatory / Series results
    u8  algo;                       # HstAlgo
    u32 n; f64 r_max; f64 h;        # grid size, radial extent R (or log step h for FftLog / Ogata)
    f64 q; f64 kr;                  # FFTLog bias q and low-ringing offset k0*r0 (7.13)
    u32 zeros_table;                # handle: j_(nu,m), J_(nu+1)(j_(nu,m)) table of the order (cached by (nu, N))
    u8  exact; f64 err_bound; u8 err_is_rigorous;   # truncation (f at R), band-limit (F at V), aliasing, quadrature error
    u32 twiddle_table;
}

$struct: FunctionHstSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  signal_class;               # if the function is used as a profile: class tag (6.3)
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST, IST, FST and MST: all HST arrays are *parallel arrays over region-dense indices* (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region); `HstNodeHot` is 16 bytes = 4 per cache line; `TecResult` and `HanRegionExt` records are sparse (one per request plus one per reduced sub-request).

## 3.3 Instantiation row: how the Hankel engine fills the TEC slots

The instantiation row of [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) 3.2 reads: kernel `J_nu(k*r)*r` on `(0, inf)`; region "`k > 0`, order `nu > -1/2`"; space "`L2` with weight `r`"; inversion "self-reciprocal (`nu` fixed)"; adjoint "self-adjoint in `L2(r dr)`"; discrete analogue "discrete Hankel / Fourier-Bessel". This design **agrees with the row in substance** and refines it as follows (each refinement is listed in 18.6 for the author of the core; **section 3.2 of the FST needs text-level corrections only, no structural change**):

| TEC slot | Hankel instantiation | Refinement of the core row |
| :--- | :--- | :--- |
| `kernel` | `A_f * J_nu(c*k*r) * r` on `(0, inf)`, `c = cb > 0`, `A_f = cb * (2*pi)**ca`; weight `r dr` (symmetric) or `sqrt(k*r) dr` (asymmetric) | `TecConvention (ca, cb)` is reused: `cb` is the kernel scale `c` (**must be positive**: `J_nu(-z) = e**(i*pi*nu) J_nu(z)` makes a negative scale order-dependent), `ca` the normalisation exponent with `A_f * A_i = c**2`; weight, radial dimension and the Fourier convention of a radial reduction live in `HanConventionExt` (the Fourier core's `ka*ki = abs(cb)/(2*pi)` becomes `A_f*A_i = cb**2`) |
| `region` | `TecRegion` on `k > 0` (excluded points = singularities of the closed form at `k = 0`, e.g. `1/k`), plus **`strip_sigma` = analyticity half-width of `k**(-nu) F_nu(k)` as an even function of `k`**: `f = O(e**(-sigma*r))` gives analyticity in `abs(Im k) < sigma` (checked on `e**(-a*r)`, whose transform `a/(k**2 + a**2)**(3/2)` is singular at `k = +-i*a`); compact support or Gaussian decay gives `sigma = +inf` (entire) | the core's `min(strip_sigma)` rule for sums is **adequate** (the strip is centred and symmetric because the transform of a profile is even in `k` after the `k**nu` factor is removed); scaling `f(a*r)` maps `sigma -> a*sigma`; multiplication by `r**p` leaves `sigma` unchanged; the r-side exponents (`alpha_r0`, `beta_rinf`) and the order go to `HanRegionExt` |
| `space` (`TecSpace`) | `L1` = `L1(r dr)` (rule 37); `L2` = `L2(r dr)` (Plancherel, rule 36); `L1L2`; `Tempered` = radial tempered distributions / the Zemanian dual of the space `H_nu` (rule 71); `Regularised` = Abel-summed (conditionally convergent rows 20, 22, 23, power rows near the window end); `Measure` = rings `delta(r - a)/r` and spectral rings `delta(k - a)/k`; `Formal` = series without a convergence claim (the slowly converging Fourier-Bessel series of `1`, row 239) | the set is the Fourier set plus the weight; the weight is `r` (symmetric) or `1` (asymmetric); `Periodic` / `Sequence` are replaced by the **grid spaces** of the finite Hankel transform (`l2` with the weights `J_(nu+1)(j_(nu,m))**2`, 10.1 rule 4) |
| `support_lo/hi` | support hull of `f` in `[0, inf)`; compact support gives an **entire** `k**(-nu) F_nu(k)` of exponential type (disc rows: `J_(nu+1)(a*k)/k`) | as Fourier (Paley-Wiener) restricted to even functions; a plan returning both `f` and `F` compactly supported is rejected |
| inversion rule | **the involution**: `H_nu**(-1) = H_nu` (rule 0, 34); with a convention `(ca, cb)`: `H^(-1) = (cb**2/A_f) * integral F J(c*k*r) k dk`; pointwise statement at `nu >= -1/2` with the midpoint at jumps (rule 35) | the core row says "self-reciprocal (`nu` fixed)": confirmed, with the convention constants of 7.2 and with the **order** required to be the same on both sides; there is **no inverse catalog**, so the consistency checks of TEC 8.4 run on one tree with an involution reverse index (6.9) |
| adjoint rule | with the pairings `<f, g> = integral conj(f) g r dr` (profile side) and `<F, G> = integral conj(F) G k dk` (spectrum side), `T_(ca,cb)^* = (A_f**2 / cb**2) * T^(-1) = (2*pi)**(2*ca) * T^(-1)`: **self-adjoint iff unitary (`ca = 0`)**; asymmetric convention: self-adjoint in `L2(dr)` (rule 38) | the core row ("self-adjoint in `L2(r dr)`") is the statement for the unitary conventions only; the weights `r` / `k` must be part of the adjoint plan, as must the dimension factor of a radial reduction (10.1; checked with the 2-D angular convention in 17.1) |
| discrete analogue | **quasi-discrete Hankel (QDHT)** and **Baddour-Chouinard DHT** on Bessel-zero grids, **finite Hankel / Fourier-Bessel series** (exact), **FFTLog** on a geometric grid (7.11-7.13) | the core row names "discrete Hankel / Fourier-Bessel"; the grids are non-uniform (zeros of `J_nu`), so the discrete adjoint is an orthogonality statement with Bessel weights (10.1 rules 5, 6) |
| convention registry | five labels (7.2): `H-A` standard, `H-B` asymmetric, `H-C` cycles, `H-D` 2-D angular, `H-E` general | the Fourier conversions change the sign and scale of the kernel exponent; the Hankel conversions change scale and normalisation (and weight), and are executed with the **radial atom rules** of 7.2 (the radial delta scales with `c**(-2)`, not `c**(-1)`) |

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; **detect the radial variable** (4.2); assign `node_kind` relative to each request's variable; `height`; hash-cons id; canonicalize | per function | HST skeleton, `ExprDag` view |
| B | **Match** | For each profile-region node: forward PHF (or the **involution reverse PHF** for an inverse / dual lookup) -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Region** | Order and its validity, existence space (L1 / L2 / absolute / conditional / Abel), r-side exponents `alpha_r0`, `beta_rinf` (peer limit queries), support hull, eigen flag, window of power laws, convention of each matched row, grid facts for discrete requests | per request (interval arithmetic + peer limit queries) | `TecRegion`, `HanRegionExt`, flags |
| D | **Plan** | Technique ladder with cost model and budgets (7, 9): order and convention alignment, property chains, special-function unification, series / discrete / numeric method selection, reduced sub-requests, hand-offs | per request (tasks) | `HstPlan` skeleton (unverified) |
| E | **Verify** | Stamps of TEC 8.4 (involution round trip, Plancherel, self-reciprocity, pairing, independent quadrature); failures continue the ladder | per result (tasks) | stamped `HstPlan` |
| F | **Emit** | Lower to VIR `hk.*` / bytecode `HK_*` / kernel ids; publish atomically | per function | code objects, summaries |

## 4.2 Stage A — iterative post-order traversal

As in the GST (section 4.2 there): explicit-stack post-order over the typed AST, no recursion, `O(nodes)`. Hankel-specific classification:

- **Radial-variable detection.** A request names its radial variable `r` explicitly (`hankel(f, r, k)`), **or** the argument of the profile is recognised as a radial form: `hypot(x, y)`, `sqrt(x**2 + y**2)`, `norm(v)`, `abs(z)` for a complex plane variable, `rho` of a `$polar` / `$cyl` coordinate declaration. A multivariate request `fourier(f(hypot(x, y)), (x, y), (kx, ky))` therefore becomes a **`RadialND` request with `n = 2`** (order 0, weight `r**0`) and `n = 3` for `norm(x3)` (order 1/2); the dimension `n` is the arity of the variable tuple, never guessed from numbers. Anisotropic arguments (`x**2 + 2*y**2`) are not radial: they stay FST requests (FST 7.12, quadratic-form Gaussian).
- **Order inference.** The order of a `Cont1D` request is an explicit field (`order=nu`), else 0 for a plain `hankel(f, r, k)` of a 2-D radial profile; for `RadialND` it is `n/2 - 1`; for `Harmonic` it is the angular index (`n` in 2-D, `l + d/2 - 1` in `R**d`, rules 42-43). An order is **never inferred from numeric values** of the profile.
- **Class of each node** relative to the radial variable: constant, `r`, scale `a*r` (class `L`), `r**2` (class `Q`), power `r**p`, decaying exponentials `exp(-a*r)` (`E`) and `exp(-a*r**2)` (`Gq`), Bessel factors `besselj(nu, c*r)` (`Pb`), disc/ring/annulus indicators (`W`), radial delta (`D`), rational function of `r**2` (`R`), `K_nu` / `I_nu` factors (`Kb`), Laguerre / Zernike polynomial factors (`Pl`).
- **Bessel operator detection.** The sub-DAG `diff(f, r, 2) + diff(f, r)/r` (also `(1/r)*diff(r*diff(f, r), r)`, `laplacian_radial(f, n)`) with an optional `- nu**2*f/r**2` is classified as an **operator node** `Delta_nu[f]` (flag `Oscillatory` not set); it triggers the Bessel-operator rewrite (7.3) and, in a PDE context, the axisymmetric PDE reduction (4.6, 10.9).

## 4.3 Statements and assignments

Identical to the GST (4.3 there): SSA-like def-use over the region, assignments `y = hankel(f)` create result slots, compound assignments split, aliasing facts come from borrow checking. A transform output used only through a pointwise multiplier and an inverse transform (`ihankel(m(k) * hankel(f))`) is a **spectral operator** (11.1).

## 4.4 Control flow

Branches whose condition depends on `r` become `PiecewiseF` splits at breakpoints (`if r < a`, `H(a - r)`, annulus tests): the transform is split into the integrals over the pieces and recognised as disc / ring / Sonine rows when the pieces match (`r**nu*(a**2 - r**2)**mu` truncated). A branch depending only on parameters leaves the request inside both arms (two plans, one cached result per arm). Loops accumulating `sum_m c_m * besselj(nu, j_m*r/R)` are Fourier-Bessel syntheses (`Series` requests); loops over a radial grid `for m in 0..N` applying a Bessel matrix are `Dht` requests. A loop whose trip count depends on `k` (adaptive summation of an oscillatory integral) is recognised as an **oscillatory quadrature** (Longman) only when the loop body is a partial integral between consecutive zeros of `J_nu(k*r)`; otherwise it is opaque.

## 4.5 Calls, functions, classes

As in the GST: callee summaries (`FunctionHstSummary`) are built bottom-up over SCCs of the call graph. A function that is used as a profile (`def beam(r): ...`) exports its class symbol, order-independent region data (`alpha_r0`, `beta_rinf`, eigen flag) and a **closed-form transform** per order requested so far (cached by `(order, convention)`). A class with `$param` fields (beam waist, aperture radius, screening length) gets `depends_on_param`; closed-form methods are symbolic in the parameters. Calls into `$std::signals`, `$std::advmath` and `$std::math` radial-profile constructors (`airy_disk`, `gaussian_beam`, `jinc`, `matern`) are bound through the binding table (6.7). Recursion: results by fixed point on summaries; an SCC without a closed form degrades to `Opaque`.

## 4.6 Equations and implicit constructs

`$solve` / PDE constructs over `(r, z)`, `(r, t)` or `(r, theta)` whose operator part is the radial Laplacian (`u_rr + u_r/r`, with `- n**2*u/r**2` for the angular harmonic `n`, with `+ u_zz`, `- u_t/alpha`, `- u_tt/c**2`) become `PdeAxi` requests: the HST applies the Hankel transform in `r`, replaces the radial operator by `-k**2` (rule 6), hands the remaining **ordinary differential equation in `z` or `t`** to the ODE catalog ([`ode.md`](../../calculus/differential-equations/ode/ode.md), via the solve / ODE peers) and inverts (rows 292-302, rules 245-261, hand-off notes in 10.9). Eigenproblems on a disc (`u_rr + u_r/r - n**2 u/r**2 = -lambda u`, `u(R) = 0`) are `Series` requests with eigenvalues `(j_(n,m)/R)**2` (row 302). Implicit radial constraints (`r**2 = x**2 + y**2`) are folded by CSE.

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the HST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to the radial variable | the variable `V` (`r >= 0`) | `Signal` | none (class `V`) |
| `hypot(x, y)`, `sqrt(x**2 + y**2)`, `norm(v)` | the radial variable of an n-D request (4.2) | `Signal` | rules 2, 3, 44 |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | linearity split; **orders must agree**; windows and strips combine by 8.1 | `Signal` | `Linearity` (4) |
| `a * b` | constant-factor extraction; **power weight** `r**p * f`; multiplication by `r**2` (Bessel operator in `k`); product of two profiles (2-D radial product theorem, `nu = 0` only) | `Signal` | 51, 52, 69 |
| `a / b` | `f/r` (order-shift recurrence), rational profiles `1/(r**2 + a**2)**p`, `sin(a*r)/r`, jinc `J_1(a*r)/r` | `Signal` | 50, rows 21-23, 112-120 |
| `a ** b` | pure powers `r**(mu-1)` (`PowerLaw`: window), `(a**2 - r**2)**mu * H(a - r)`, `r**nu * e**(-a*r**2)` | `Signal` / `PowerLaw` | table rows 12, 13, 15, 17 |
| `f(a*r)`, `f(r/a)` | **scaling**: `(1/a**2) F_nu(k/a)`, order and strip scale | `Signal` | 5, 59, row 194 |
| `diff(f, r)`, `diff(f, r, 2)`, `r*diff(f, r)` | derivative-shift pairs (order changes by 1), Bessel operator, `r*f'` | `Signal` | 7, 50, 62, 176-178 |
| `diff(f, r, 2) + diff(f, r)/r - nu**2*f/r**2` | **Bessel operator** `Delta_nu`: multiplier `-k**2`, iterated `(-k**2)**m` | operator | 6, 62, 63, row 192 |
| `delta(r - a)/r`, `delta(r)/r`, `J_nu(a*r)` | ring / origin / spectral-ring atoms | `Distribution` | 70, rows 10, 24, 103, 111 |
| `exp`, `sin`, `cos`, `sqrt`, `log`, `erf` of `a*r`, `a*r**2` | catalog function (parameter unification when scaled) | `Signal` | rows 16-23, 80-99, 145-149 |
| `besselj`, `bessely`, `besseli`, `besselk`, `struveh`, `hankel1`, `hankel2` factors | Bessel factor `Pb` / `Kb`: Weber exponential integrals, Bessel-Gauss, Matern; **`hankel1`/`hankel2` are Hankel *functions*, not transforms** (disambiguation, 5.4 route `DIS`) | `Signal` | rows 105, 117, 121-122, 144-145 |
| `hyp1f1`, `hyp2f1`, `laguerre`, `zernike_radial`, `legendre` | special-function profile (7.5.1) | `Signal` | 150, 151, 234, 235 |
| `abs`, `max`, `min`, `floor`, ternary, `$match` | disc / annulus / truncated forms, split at breakpoints | `PiecewiseF` | rows 11-13, 98-103 |
| `x[m]`, `a[i]`, `sum(...)` over a radial grid | `Discrete` samples (DHT) or Fourier-Bessel coefficients | `Discrete` | 200-208, 218 |
| `hankel(...)`, `ihankel(...)`, `fftlog(...)`, `qdht(...)`, `$eval("hankel ...")`, catalog `H_nu{f}(k)` text | **a request** | request | 6.6, 6.7 |
| `fourier(f(hypot(x, y)), ...)` | radial request: the FST sends it here (10.8) | request | 2, 3, 44 |
| `(a, b, c)` tuple, vector field | componentwise (angular harmonics in 2-D) | `Signal` | structural |
| class construction, `$await h` | constants / pass-through | by value | 4.4, 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the HST adds no statement kinds, it only recognizes **where a request sits**, what it depends on, and which statement sequences are **spectral operators** (11.1) or **radial PDE steppers** (4.6). `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.16) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Sampled data (arrays, buffers) on a radial grid | `Dht` request on a Bessel-zero grid, or `LogGrid` on a geometric grid; algorithm from length, spacing and layout (7.11-7.13) |
| Coefficient arrays of a Fourier-Bessel series | `Series` request (synthesis / analysis) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the HST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of the catalog and the container

*Computed* from [`hankel-transforms.md`](./hankel-transforms.md) (SHA-256 `9a8c8b95...4f176`, 404 lines by the helper, **330 leaves = 158 rows + 172 rules**, 6 parts, 13 chapters, 25 groups, 0 parser anomalies, 18 group rows) and [`hankel-tree-container.md`](./hankel-tree-container.md) (SHA-256 `972143d8...f408`, 563 lines). There is **one** tree and **one** catalog (no inverse catalog): both directions run on the same 330 leaves, through the involution (6.9). **329 distinct container keys** (the helper reproduces the container's FNV-1a values): the only shared key is the pair of leaves **125 and 181** (the identical row `H_(3/2){f}(k)` stated in two tables).

**Route legend** (how the HST reaches the leaves; 23 routes). The route of each leaf is a chapter/group-level assignment by explicit ordinal list (and, for pair rows, by the shape of the result: a result with `I_nu`, `K_nu`, `Laguerre`, `1F1`, `2F1`, an elliptic integral or `arccos` is `SPF`, the rest `TBL`); it is **not** a semantic proof.

| route | meaning | reached by |
| :-: | :--- | :--- |
| `DEF` | definition, conventions (symmetric, asymmetric, cycles, 2-D angular), inversion theorem, Plancherel, existence, Hankel's repeated integral (rules 0, 1, 34-40, 71) | **guards and space facts** (7.7), the convention registry (7.2), never rewrites |
| `RFE` | radial Fourier equivalence: 2-D / n-D, Fourier-Hankel decomposition (Bochner), Jacobi-Anger, dimension shifting, Abel transform and the Abel-Fourier-Hankel cycle, Candel route, `H_0` / `F_3` / `F_1` identities | `Radial` rung (7.12), FST hand-off |
| `OPR` | operational rules: linearity, scaling, Bessel operator, derivative-shift recurrences, order shift, `k`-differentiation, `r**2` multiplication, Parseval, power-weight Parseval, radial derivative operator, radial Laplacian, fractional Laplacian | the **rewrite engine** (7.3, `Structural`) |
| `CNV` | convolution-like rules: Hankel convolution, Delsarte translation, Bessel product (Gegenbauer addition), Hirschman convolution, radial 2-D convolution and product theorem | `ProductConv` rung (7.5): **no simple form**, stated |
| `SRF` | self-reciprocal functions and fixed points (Laguerre-Gauss eigenfunctions, `1/r`, Gaussian, disc/jinc pair) | `SelfRecip` rung (7.3), eigen flag |
| `MEL` | Hankel as Mellin multiplier, Mellin-Barnes representation | `Mellin` rung (7.10), hand-off 10.6 |
| `ASY` | small-k moments, large-k asymptotics from small-r behaviour, smooth-function decay, zeroth moments, asymptotic checks | `Asymptotic` rung (7.10.1) |
| `DST` | Hankel transform of the radial delta at the origin (distributions: rule 71 is in `DEF`) | `Distribution` rung (7.6) |
| `INT` | closure / orthogonality, Weber-Schafheitlin, Weber, Lipschitz-Hankel, Sonine, Weber second exponential, and the 16 numerically checked Bessel-integral value rows | `Integral` rung (10.2), pair lookup at a point |
| `STA` | Bochner-Schoenberg positive-definiteness, Matern covariance | positivity check (7.7), `Special` |
| `TBL` | elementary pair rows: impulses, truncated powers, Gaussians, exponentials, Yukawa, algebraic kernels, trigonometric and Bessel pairs, half-integer orders, additional order-0/1 pairs | forward PHF + regex fusion (`PhfExact`, `RegexFusion`); involution reverse PHF |
| `SPF` | special-function pairs: `K_0`, Bessel-Gauss (`I_nu`), Laguerre-Gauss, Matern-Whittle (`K_nu`), `1F1` / `2F1` power-exponential rows, OTF, Hankel-Weber addition, hypergeometric rules | **special-function unification** (7.5.1) |
| `RFP` | the 16 radial Fourier pair rows in `R**2`, `R**3`, `R**n` | `Radial` rung: pair lookup then conversion to the request's Fourier convention |
| `KER` | Bessel kernels for the common orders (`J_0`, `J_1`, `J_(1/2)`, `J_(-1/2)`, `J_(3/2)`, `J_(5/2)`, `J_(n+1/2)`) | kernel evaluator (`HK_BESSEL`), half-integer reduction (7.12) |
| `IDN` | order-specific identities and worked order-0/1/1/2 conversions, half-integer transforms as sine/cosine reductions | `Weight` rung and `Radial` rung |
| `CHK` | worked Parseval checks (disc, Gaussian) | Parseval stamp (8.4) fixtures |
| `SER` | Fourier-Bessel / Dini series, finite Hankel transform, Neumann / Robin cases, convergence, spectral decay, expansion rows and norms, finite-Hankel PDE rows | `Series` rung (7.11), 10.1 rule 4 |
| `NUM` | QDHT, direct quadrature, Siegman, Talman, FFTLog, Ogata, Longman, Levin / Filon, contour rotation, Baddour-Chouinard DHT, Johnson-Sidi, fast multipole | numeric ladder (7.11-7.14) |
| `IDX` | related index transforms: Hankel-Clifford, Kontorovich-Lebedev, Mehler-Fock, Weber, Meijer, family relations, Meijer-G / Fox-H kernels, modified (`I`, `K`) kernels | `IndexTransform` requests: table where the pair is stated, `Special` / `Numeric` otherwise (7.13) |
| `PDE` | axisymmetric Laplace, Poisson, Helmholtz, heat, wave, membrane, Schrodinger, plates, Boussinesq, dual integral equations, electrostatics, angular-harmonic decomposition, eigenproblems; the Hankel-space solution rows | `PdeAxi` requests (4.6), hand-off 10.9 |
| `OPT` | Sommerfeld / Weyl identities, Fresnel / Fraunhofer diffraction, Airy disc, encircled energy, annular apertures, OTF, angular spectrum, Bessel / Gauss / Laguerre-Gauss beams, lenses, piston radiators, waveguides, seismic wavenumber integration, discrete wavenumber, Radon, Fraunhofer row | application pairs: table + `PdeAxi` / `Oscillatory` |
| `ML` | rotation-invariant layers, steerable / circular-harmonic CNNs, Hankel spectral layers, Zernike moments, Fourier-Bessel features, tomography, plasma diagnostics, Fourier-Bessel neural operators | `Dht` / `Series` plans + adjoint rules (10.1) |
| `DIS` | disambiguation: Hankel **functions** (12 rules, 303-314), Hankel **matrices** (10, 315-323, 329), Hankel **contours** (5, 324-328) | **name-resolution guards only** (6.7): the HST never treats `hankel1/2`, a Hankel matrix or a loop contour as a transform request |

**Totals per route** (*computed*, leaves = rules + rows): `TBL` 56 (0 + 56), `PDE` 32 (19 + 13), `DIS` 27 (27 + 0), `OPT` 23 (22 + 1), `INT` 22 (6 + 16), `SPF` 19 (4 + 15), `SER` 18 (9 + 9), `OPR` 17 (14 + 3), `RFP` 16 (0 + 16), `NUM` 15 (15 + 0), `RFE` 14 (11 + 3), `IDX` 11 (11 + 0), `DEF` 10 (10 + 0), `IDN` 9 (0 + 9), `ML` 9 (9 + 0), `ASY` 8 (3 + 5), `KER` 7 (0 + 7), `CNV` 6 (6 + 0), `SRF` 4 (1 + 3), `MEL` 2 (2 + 0), `STA` 2 (2 + 0), `CHK` 2 (0 + 2), `DST` 1 (1 + 0); sum **330** (172 rules + 158 rows). The 172 **rule leaves** split by route as `PDE` 19, `DIS` 27, `OPT` 22, `NUM` 15, `OPR` 14, `RFE` 11, `IDX` 11, `DEF` 10, `SER` 9, `ML` 9, `INT` 6, `CNV` 6, `SPF` 4, `ASY` 3, `MEL` 2, `STA` 2, `SRF` 1, `DST` 1: only the 14 `OPR` rules (plus the 11 `RFE` rules that carry exact scaling) are **property rewrites**, the 6 `CNV` rules are the convolution-like rules the engine states as *having no simple form*, 27 are name guards, 10 + 2 + 2 + 3 are guard / theorem / asymptotic facts, and 26 are numerical-algorithm and index-transform rules.

| branch | chapter | leaves | rule | row | route mix (*computed*) |
|:---|:---|---:|---:|---:|:---|
| P01.C01 | Core Hankel Definitions & Operational Rules | 10 | 10 | 0 | `OPR` 5, `DEF` 2, `RFE` 2, `CNV` 1 |
| P01.C02 | Hankel Transform Pairs Table | 15 | 0 | 15 | `TBL` 14, `SPF` 1 |
| P02.C01 | Advanced Hankel & BVP Theorems | 4 | 4 | 0 | `PDE` 1, `OPT` 1, `SER` 1, `NUM` 1 |
| P02.C02 | Advanced Hankel Table | 5 | 0 | 5 | `PDE` 2, `SER` 2, `OPT` 1 |
| P03.C01 | Core Rules (conventions, inversion, Fourier-Hankel-Abel cycle) | 46 | 46 | 0 | `RFE` 9, `OPR` 9, `DEF` 8, `INT` 6, `CNV` 5, `ASY` 3, `MEL` 2, `STA` 2, `SRF` 1, `DST` 1 |
| P03.C02 | Extended Hankel Transform Pairs Table | 65 | 0 | 65 | `TBL` 37, `RFP` 16, `SPF` 12 |
| P03.C03 | Exponential and Algebraic Family Pairs and Bessel Integral Constants | 23 | 0 | 23 | `INT` 16, `TBL` 5, `SPF` 2 |
| P03.C04 | Kernel, Order and Worked Identity Table | 32 | 0 | 32 | `IDN` 9, `KER` 7, `ASY` 5, `RFE` 3, `OPR` 3, `SRF` 3, `CHK` 2 |
| P04.C01 | Core Rules (discrete and fast algorithms, series, index transforms) | 38 | 38 | 0 | `NUM` 14, `IDX` 11, `SER` 8, `SPF` 4, `ML` 1 |
| P04.C02 | Fourier-Bessel and Hankel Series Table | 7 | 0 | 7 | `SER` 7 |
| P05.C01 | Core Rules (PDEs, optics, acoustics, seismology, electrostatics, ML) | 47 | 47 | 0 | `OPT` 21, `PDE` 18, `ML` 8 |
| P05.C02 | Axisymmetric PDE Table | 11 | 0 | 11 | `PDE` 11 |
| P06.C01 | Disambiguation: Hankel functions, Hankel matrices, Hankel contours | 27 | 27 | 0 | `DIS` 27 |
| **total** | 13 chapters, 25 groups | **330** | **172** | **158** | |

**Groups** (25): P01.C01 rules 10; P01.C02 impulses/algebraic/power laws 6, exponentials/Gaussians/Yukawa 6, trigonometric and Bessel 3; P02.C01 rules 4; P02.C02 general 5; P03.C01 rules 46; P03.C02 order-nu Gaussian/exponential/Laguerre-Gauss 13, truncated powers/disks/rings/Sonine 11, algebraic/Matern/Yukawa 9, Bessel functions/Weber-Schafheitlin/jinc 8, half-integer orders 8, radial Fourier transforms in `R**2` and `R**3` (and `R**n`) 16; P03.C03 additional order-0/1 pairs 7, integral constants 16; P03.C04 Bessel kernels 7, order-specific identities 10, worked identity checks 15; P04.C01 rules 38; P04.C02 Fourier-Bessel expansions 4, Hankel inversion and norms 3; P05.C01 rules 47; P05.C02 Hankel-space solutions 8, angular decomposition 3; P06.C01 rules 27.

**Order tags of the pair-like rows** (*computed*, heuristic text parse of the row names, 158 rows): fixed `nu = 0` 35, `nu = 1` 4, `nu = 1/2` 3, `nu = 2`, `nu = -1/2` and `nu = 3/2` one each (45 fixed-order rows); general order (`nu`, `order nu`) 36; no order tag (value rows, applications) 77. A fixed-order row is a **guard on the order** (`order == 0`), a general-order row binds the order as a *parameter* of the leaf (6.4).

**Catalog observations used by the engine** (*computed* or read; each is also an open item in 18.6): (a) **329 distinct container keys**; the shared pair 125/181 is one row stated twice, resolved by identity (equal results); (b) **87 pair-like rows** (71 pair-table rows + 16 radial Fourier rows) give **82 distinct profile texts and 80 distinct transform-side texts** after removing the trailing condition clause; the **7 groups of rows sharing a transform text are exactly the rows stated in both the basic and the extended pair tables** (leaf pairs 12/94, 13/95, 16/82, 18/86, 19/111, 20/107, 21/108, all with equal results), while **4 groups share a profile text and differ only by order** (`e**(-a*r**2)`: `nu` 0 and 1; `e**(-a*r)`: `nu` 0, 1 and general; `e**(-a*r)/r`: `nu` 0 and general; `r**(-1/2) e**(-a*r)`: `nu` 1/2 and -1/2), which is why **the order is part of the pair key** (6.4, 6.9); (c) leaf 37 (*Hankel Transform Existence*) is cut by the container at the arrow `F_nu(k) -> 0`: the expression cell ends at `F_nu(k)` and the statement begins at `0 as k -> inf`, the only rule containing an arrow (**generator defect to report**, rejected by the pattern generator as a dangling operator, 6.4); (d) row 154 (`J_0(a*r)/(r**2 + b**2)`) has a garbled result cell (`I_0(a_<*...) = I_0(min(a, k)*b)*K_0(max(a, k)*b)`); the engine uses the intended `I_0(b*min(a, k)) * K_0(b*max(a, k))` (checked in 17.3) and reports the typographic defect; (e) rule 233 is titled "2F1 Form" but states a `1F1` formula (`r**(mu-1) e**(-a*r**2)`), rule 232 is titled "Struve and Lommel" but states the `2F1` form of `r**mu e**(-a*r)`; the engine binds by the formula, not the title; (f) the catalog states the Hankel transform of `r**nu` through the power row only (Abel sense; at `mu = nu + 1` the Gamma ratio vanishes, 7.6); (h) rule 237 states the Fourier-Bessel coefficient decay as `m**(-3/2)` for `f(R) = 0` and `m**(-1/2)` for `f(R) != 0`; measured on `f = 1`, `1 - r**2`, `(1 - r**2)**2`, `1 - r` (`nu = 0`, `R = 1`, 7.8) the rates are `m**(-1/2)`, `m**(-5/2)`, `m**(-5/2)`, `m**(-2)`: the statement is confirmed only for `f(R) != 0` and **reported as a catalog defect candidate**; (g) the Sonine first integral and the Matern-Whittle row 145 are the same identity with different parametrisation (`r**mu K_(nu-mu)` against `r**nu (r**2 + a**2)**(-mu-1)`), used by the inverse ladder (7.10).

---

# 6. THE MATCHING ENGINE (HANKEL TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete`-without-grid | `O(1)` | no match needed (constant: factored by linearity; discrete: DHT planner 7.11) |
| 2 | **Forward PHF** on canonical key32 (container section 7), then canonical-hash verification (constants `a, b, r0, mu, n` bound as *parameters* of the leaf; the **order** bound as a parameter of general-order leaves and compared as a guard for fixed-order leaves); **for an inverse request or a dual lookup, the involution reverse PHF** on the key of the transform-side text at the same order (6.9) | `O(1)`, <= 2 probes | `PhfExact` / `PhfReverse` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (affine argument, equality marker, Bessel-factor argument, window class, order) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference -> `lookup_name` (special-function and named-profile registry) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, constant multiple, product, composition with a scale, derivative, Bessel operator, weight `r**p`) | `O(1)` | `Structural` |
| 6 | `@hk_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (radial n-D -> FST; power-exponential -> Mellin symbol; rational in `r**2` -> partial fractions on `u = r**2`; Hankel-type integral -> IST; series-friendly -> series) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.14) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16101` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`catalog-profile(a*r)`, `r**p * g`, `exp(-a*r**2) * besselj(nu, b*r)`, `g * g`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and *non-regular* conditions specific to Hankel (the scale is a *constant* `a > 0`; two jinc/disc radii are equal; the order of a Bessel factor equals the request's order or equals it plus one; a window exponent lies in the window; an order lies in its validity range) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the HST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "hk:" kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "V"        # the radial variable r (or k for an inverse request)
             | "C"        # constant w.r.t. the variable (any)   | "C0" "C1" "C2" "Cm1" "Ch"   # value-specialized constants; Ch = one half
             | "L"        # scale a*V with a > 0 constant (the affine class of a Hankel profile; shift is NOT a Hankel wrapper)
             | "Q"        # quadratic: a*V**2 (+ constant): Gaussian / Sonine exponent
             | "R"        # rational function of V**2
             | "E"        # exp of -a*V (decaying exponential)
             | "Gq"       # exp of -a*V**2: Gaussian
             | "Pw"       # pure power V**p (PowerLaw: window)
             | "Pb"       # Bessel factor J_nu(c*V) (kernel-type factor: orthogonality, Bessel-Gauss, Weber)
             | "Kb"       # modified Bessel factor K_mu(a*V) or I_mu(a*V) (Matern, Whittle)
             | "T"        # sin or cos of a*V (half-integer-order reductions, sin(a r)/r)
             | "W"        # compact-support window factor: H(a - V), annulus, (a**2 - V**2)**mu * H(a - V)
             | "D"        # radial delta family: delta(V - a)/V, delta(V)/V
             | "Pl"       # polynomial factor: Laguerre L_n^(nu)(c*V**2), Zernike radial R_n^m(V)
             | "S"        # sum of catalog-class terms (linearity candidate; orders must agree)
             | "I"        # discrete radial sample array f(r_m) / coefficient array
             | "Y"        # spectrum-side expression (inverse requests, involution)
             | "G"        # general unclassified profile sub-expression
             | "U"        # unclassified
             | "M"        # matrix / tensor valued
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fjinc, Fscale, Fbg)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n
```

The class lattice used by verify is `V < L < Q`, with `E`, `Gq`, `Pw`, `Pb`, `Kb`, `T`, `W`, `D`, `Pl` as separate branches, `R` above `Q`, `S` above sums, and `G` above all (a `G` node can later be proved `L`/`Q`/`E` and re-classified, never the reverse). **Note**: the class `Em` (frequency shift) and the shift wrappers of the FST have **no Hankel counterpart**: the Hankel transform has no translation or modulation theorem in simple form (7.5); the nearest rules are scale `L`, the power weight `Pw` and the Bessel-factor `Pb`.

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `exp(-a*r**2)` at order 0 | `pow/2 V C2` -> `Q`; `mul/2 Cm1 ...`; `call:exp/1 Q` -> **`K16`** (row `Gaussian e**(-a * r**2) (nu = 0, Re(a) > 0)`) |
| `r*exp(-3*(2*r)**2)` at order 1 | `mul/2 C2 V` -> `L`; `pow/2 L C2` -> `Q`; `mul/2 Cm1 ...`; `call:exp/1 Q` -> `Gq`; `mul/2 V Gq` -> **fusion `Fscale`**, then the weighted-Gaussian row `K17` with `a = 12` (or scale rule on `r*exp(-3*r**2)`) |
| `j1(r)/r` (jinc) | `call:besselj/2 C1 V` -> `Pb`; `div/2 Pb V` -> **`Kjinc`** (row `J_1(a*r)/r -> H(a - k)/a`, `a = 1`) |
| `(2*j1(r)/r)**2` | `div/2 Pb V` -> `Fjinc`; `mul/2 Fjinc =` -> **`K(2*J_1(a*r)/(a*r))**2`** (equality marker, row `(4/(pi*a**2))(arccos ...)`) |
| `exp(-r**2)*j0(2*r)` | `call:exp/1 Q` -> `Gq`; `call:besselj/2 C0 L` -> `Pb`; `mul/2 Gq Pb` -> **`Kbg`** (Bessel-Gauss row, `I_nu` result) |
| `exp(-r)/r` | `call:exp/1 L` -> `E`; `div/2 E V` -> **`Kyukawa`** (rows `e**(-a*r)/r`, order 0: `1/sqrt(k**2 + a**2)`) |
| `1/(r**2 + 1)` | `pow/2 V C2` -> `Q`; `add/2 Q C` -> `Q`; `div/2 C1 Q` -> `R`; **`K21`** (row `(r**2 + a**2)**(-1) -> K_0(a*k)`) |
| `heaviside(1 - r)` | `sub/2 C1 V` -> `L`-negated; `call:H/1 L` -> `W`; **`K11`** (row `Step disk H(a - r)`) |
| `delta(r - 2)/r` | `sub/2 V C2`; `call:delta/1 ...` -> `D`; `div/2 D V` -> **`K10`** (row `Radial delta delta(r - r_0)/r -> J_nu(k*r_0)`) |

## 6.4 Compiling the rule automaton (`HstRuleAutomaton`)

At build time the Hankel tree (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[VLQ]`); `U` accepts any profile class.
- **Pattern generation from catalog text**: catalog expressions use `r` for the variable, `a, b, r_0, mu, n` for constants, `nu` for the order, `J_nu(...)`, `K_nu(...)`, `I_nu(...)` for Bessel factors and `H(...)`, `delta(...)` for the window / ring atoms; the generator tokenizes the expression, maps constants to `C`, `r` to `V`, `a*r` to `L`, `r**2` to `Q`, `f(r)`/`g(r)` to `G`/`U`, and moves each parenthesized side condition (`(nu = 0)`, `(a > 0)`, `(Re(a) > 0)`, `(-nu - 1 < Re(mu) < 1/2)`, `(nu > -1)`) into a **`DomainGuard`** attached to the leaf; the order tag `(nu = c)` becomes an **order guard** `order == c`, the tag `(order nu)` a bound **order parameter**. The guard is not part of the regex. A cell that ends in a dangling operator (leaf 37, 5.4) is **rejected by the generator** (a build-time format error carrying the container errors `E8321` / `E8322` / `E8328`), never compiled.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). General-order rows lose to fixed-order rows with the same shape only when the order guard holds (`e**(-a*r)` at order 0 prefers row 18 `a/(k**2 + a**2)**(3/2)` over the general-order row of the extended table).
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **scale test** (`a` constant positive), **Bessel-argument test** (the argument of a `Pb` factor is `c*r` with constant `c`; its order is the request order or the order plus one, as the row states), **window test** (`mu` inside its window), the leaf's `DomainGuard`, the **order guard**. A regex hit alone never decides a match.
- **Set size** *computed*: 87 pair-like rows (71 pair-table rows + 16 radial Fourier rows), 16 Bessel-integral value rows and 7 kernel rows are flat-matchable: **110 patterns** against `RegexLimits.max_set_patterns = 4096` -> `ceil(110 / 4096) = 1` shard, far below the limit; the 172 rule leaves are structural combinators, the 27 disambiguation rules are name guards; the hot set holds only the fusion-trigger transitions (target: a few tens of patterns).
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the tree SHA-256 value (container `972143d8...`, catalog SHA in section 19).

### Built-in fusion families (each target is a catalog leaf, a rule, or a property chain)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / chain (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, U)` | `Linearity` (rule 4) | `C` free of `V` |
| Scale argument | `call:F(L)`, `pow(L, Cn)`, `exp(neg(L))` | table leaf `F` + `Scaling Property`: `H_nu{f(a*r)} = F_nu(k/a)/a**2` | `a` positive constant |
| Power weight | `mul(Pw, G)`, `mul(V, G)` | order-shift / weight rules: `H_nu{r**2 f}` = minus the Bessel operator on `F_nu` (rule 52), `H_(nu+1){r f} = -k**nu d/dk (k**(-nu) F_nu)` (rule 51) | `r**p f` transformable (window) |
| Bessel operator | `add(diff2, div(diff1, V))`, `sub(..., div(mul(C, G), pow(V, C2)))` | `Delta_nu`: multiplier `-k**2` (rules 6, 62), iterated `(-k**2)**m` | boundary term vanishes (7.3) |
| Derivative shift | `mul(pow(V, Cn), diff(mul(pow(V, Cm), G)))` | `H_nu{r**(nu-1) (r**(1-nu) f)'} = -k H_(nu-1)f` and the raising twin (rule 7) | powers match the order |
| `f/r` | `div(G, V)` | order-shift recurrence (rule 50): `(k/(2*nu))(H_(nu-1)f + H_(nu+1)f)` | `nu != 0`, `f/r` transformable |
| Square (equality) | `mul(U, =)` | squared-jinc leaf `(2 J_1(a*r)/(a*r))**2`, otherwise the 2-D radial product theorem (`nu = 0`, rule 69) | hash-cons equality |
| Product of two catalog profiles | `mul(K, K)`, `nu = 0` | 2-D radial product theorem: `(1/(2*pi)) F ** G` (2-D convolution of radial transforms; disc overlap area for two jinc factors); **no rule for `nu != 0, +-1/2`** | `nu = 0`; both radial |
| Bessel-Gauss | `mul(Gq, Pb)`, `call:exp(Q) * besselj` | row `e**(-a*r**2) J_nu(b*r) -> (1/(2a)) e**(-(k**2+b**2)/(4a)) I_nu(b*k/(2a))` | order of the factor equals the request order |
| Weighted Gaussian / Laguerre-Gauss | `mul(Pw, Gq)`, `mul(Pw, Gq, Pl)` | rows `r**nu e**(-a r**2)`, `r**nu e**(-b r**2) L_n^(nu)(2 b r**2)` (eigen flag when `b = 1/2` after scaling) | exponent of `Pw` equals the order |
| Disc / Sonine | `mul(W, Pw)`, `pow(sub(C, Q), Cmu) * H` | disc, truncated power, parabolic disc, Sonine second integral, Zernike pieces | `mu > -1` |
| Causal exponential (radial) | `div(E, V)`, `mul(Pw, E)`, `E` | rows `e**(-a r)`, `e**(-a r)/r`, `r**nu e**(-a r)` (Yukawa family), `1F1` / `2F1` rows | `a > 0` |
| Algebraic / Matern | `pow(add(Q, C), Cm)`, `mul(Pw, Kb)` | Sonine first integral, `(r**2 + a**2)**(-mu-1)`, `r**mu K_(nu-mu)(a*r)` | `-1 < nu < 2*mu + 3/2` |
| Radial delta | `div(call:delta(sub(V, C)), V)` | ring row `J_nu(k*r0)`, origin row (rule 70) | `r0 > 0` |
| Dirichlet partial sums | `sum(mul(C, Pb), idx)` | Fourier-Bessel synthesis (rules 200, 205) | zeros are those of the stated order |
| Sum of catalog terms | `add(K, K)`, `add(S, K)` | `Linearity` | each term transformable **at the same order**; **no split of a sum whose parts have no common space** |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The HST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.{}]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= hankel|ihankel|H_nu|H_c|H_asym|qdht|iqdht|dht|fftlog|ogata|order|inf|J_nu|besselj
```

The catalog's operator spellings `H_nu{f}(k)`, `H_nu**(-1){F}(r)`, `H_0{f}`, `H_(1/2){f}`, `F_2{f}(k)`, `F_d{f}(k)` are parsed as request nodes (`{...}` groups the argument, the trailing `(k)` names the output variable, the subscript is the **order**, an `F_d` head selects `RadialND` with `n = d`). `inf` is a keyword only inside bounds. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16106`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`HstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to tree leaves, for leaves that cannot be recognized from shape alone (`APP` entries) **and the name-resolution guards of the `DIS` route**:

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `hankel`, `ihankel`, `hankel_asym`, `hankel_cycles`, `fourier_radial`, `qdht`, `iqdht`, `dht`, `fftlog`, `ogata`, `fourier_bessel`, `dini`, `finite_hankel`, `abel`, `iabel`, `$eval("hankel ...")`, `$hk` (**PENDING CONVENTION**) |
| Profile constructors | `jinc`, `airy_disk`, `gaussian_beam`, `bessel_beam`, `laguerre_gauss`, `zernike_radial`, `matern`, `yukawa`, `lorentz_radial`, `disc`, `annulus`, `ring` (rows of P01.C02, P03.C02-C04) |
| Bessel family | `besselj`, `bessely`, `besseli`, `besselk`, `struveh`, `lommel`, `jn_zeros` (kernel evaluator `HK_BESSEL`, zero tables) |
| Distribution atoms | `delta` (ring `delta(r - a)/r`, origin), `H` (disc), `sign` |
| **Disambiguation guards (`DIS`)** | `hankel1`, `hankel2`, `hankel_matrix`, `hankel_det`, `hankel_contour`, `hankel_loop`, `sph_hankel1/2`: **never** matched as a transform request; a request whose head or operand is one of these names is resolved by the guard (Hankel *function* kernel for the Sommerfeld-Hankel representation, row/rule 314, is routed to the residue/contour engine, a Hankel *matrix* to the matrix engine, a Hankel *contour* to the residue engine) |
| Signals / PDE libraries | `$std::signals` (radial filters, optics, acoustics), `$std::advmath` calculus / diffeq / geometry-fields (axisymmetric solvers), `$std::numerics` (Bessel zeros, special functions) |
| Layers | Sentinel activation registry via `NamedClass`; rotation-invariant / steerable layers (`radial_conv2d`, `circular_harmonic`, `hankel_layer`) bound to `Dht` / `Series` plans |
| Linear algebra | `$std::linalg`: orthogonal / symmetric matrices (QDHT matrix `T`), diagonal weight scaling |

A profile intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `hankel-regex.csv`, `hankel-regex-sets.csv`, `hankel-id-map.md`. **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** The catalog has no id column, so the HST allocates ids by the word layout `word32 = bank << 16 | pid` with **`bank = 0x0019`** (**PENDING CONVENTION**: the integral engine uses bank `0x0000`, the Fourier engine `0x0010 / 0x0011`, the Mellin engine `0x0018`) and `pid = block << 8 | slot`, where `block` = global chapter index in catalog order and `slot` = position of the leaf in its chapter, appended **never reused**. The 13 chapters take blocks `0x00..0x0C`; the largest chapter (P03.C02, 65 leaves) fits one block, so the *wide-chapter rule* (`ceil(n/256)` blocks) is not triggered; 243 blocks remain free for growth. A regex hit carries the permanent id, resolved to the leaf through the tree's `pid_to_leaf[]` table, then to the 8-byte hot leaf; ordinals change on rebuild, ids do not.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf or disambiguation guard | binding table (6.7) |

## 6.9 Forward and reverse keys: the involution reverse index `[TEC]` (Hankel instantiation)

The tree keys each pair by the FNV-1a of its **profile-side** text. Because `H_nu` is its own inverse **at the same order** (rule 0, 34, 36), every pair row `f <-> F_nu` is also the pair `F <-> f` at order `nu`: **no mirrored inverse catalog exists and none is needed**. The HST keeps **one PHF** and adds a **reverse index** for every pair-like row: the key32 of the canonical **transform-side** text with the entry `(leaf, role = Inverse)`, **keyed together with the order** (an order guard `nu = c` of the row, or the parameter order of a general row). *Computed*: the 87 pair-like rows give 82 distinct profile texts and **80 distinct transform-side texts after removing the trailing condition clause, 7 groups sharing a transform text** (the rows stated twice, 5.4 observation (b)); two rows sharing a transform text **and an order** must give equal results after canonicalisation, else a catalog defect is reported (property test 18.4); the 4 profile-text groups that differ only by order are separated by the order component of the key. Consequences:

- an inverse lookup `ihankel(Y, k, r, order=nu)` first probes the reverse index (a hit **is** a forward row read right-to-left), then the forward PHF (many transform-side texts are themselves profile-side texts: `e**(-k**2/2)`, `1/k`), then the fusion shards; there is no native inverse PHF;
- the lookup is the **involution rung** (7.3, `SelfRecip`): `H_nu{F} = f` is *the forward engine applied to `F` with the inverse constants of the convention* (7.2); the ladder's duality budget is spent exactly as in TEC 7.3 (budget 1, result must be a table hit);
- the convention label of the hit decides the **conversion** applied before the result is returned (7.2): the key is convention-independent because constants are parameters and the variable is canonical (`r`, `k`); a row stored in the cycles convention is keyed after the registry substitutes `rho -> k/(2*pi)`;
- the **self-reciprocal rows** (`1/r <-> 1/k`, Gaussian at `a = 1/2`, Laguerre-Gauss, disc/jinc pair, rows 14, 195-197, 234) are fixed points of the index: the lookup returns the same leaf from both sides, and the eigen flag (`HanRegionExt.eigen`) is set.

The same two-key scheme is what the sibling engines use for their forward/inverse catalogs (3.2): `TecPairIndex { fwd_phf, rev_index }`; for the Hankel engine `rev_index` is built from the **same** tree.

---

# 7. THE TECHNIQUE LADDER AND THE HANKEL INSTANTIATION OF THE TRANSFORM-ENGINE CORE

## 7.1 Order, rung contract and early exit

A request that is not satisfied directly by an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified closed form, series or numerical program), **Reduced** (a new, strictly simpler sub-request; the rung's identity is recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable". Rung number = `HstTechnique` value + 1.

| # | Rung (`HstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 1 | `Table` — forward PHF / involution reverse PHF / regex flat match (7.4) | profile (or transform) head matches a leaf with the right order | no |
| 2 | `Linearity` — sums and constant factors at one common order (7.3) | `add`/`sub`/`mul(C, U)` at the root | no |
| 3 | `AffineArg` — scale `f(a*r)`, `a > 0` (7.3) | catalog profile with scaled argument | no |
| 4 | `Operator` — Bessel operator, iterated, radial / fractional Laplacian, derivative-shift pairs (7.3) | operator node of 4.2, `diff` of a profile | yes |
| 5 | `Weight` — `r**2 f`, `r f`, `f/r`, `f'` (order changes by 1, 7.3) | those wrappers | yes |
| 6 | `ProductConv` — products, squares, Hankel / radial convolution, **or the statement that no diagonal form exists** (7.5) | two non-constant factors, `conv_h` | yes |
| 7 | `SelfRecip` — one involution probe, eigenfunction test (7.3, 7.10.2) | spectrum-side catalog shape in the profile slot, eigen-flag candidate, inverse request | no (budget 1) |
| 8 | `Radial` — n-D radial Fourier, angular harmonics, Abel route, half-integer sine/cosine reduction (7.12) | `RadialND`, `Harmonic`, `Abel`, order `+-1/2` | yes |
| 9 | `Special` — parameter unification of the Gaussian-, exponential-, Sonine-, algebraic-, Bessel-power families (7.5.1) | classes `Gq`, `E`, `Pb`, `Kb`, `Pl`, `R` | yes |
| 10 | `Series` — finite Hankel / Fourier-Bessel / Dini (7.8) | `Series` kind, compact interval with zero set | yes |
| 11 | `Distribution` — Abel regularisation, ring and origin atoms, powers outside the window (7.6) | non-`L1` profiles, `Distribution` / `PowerLaw` nodes | yes |
| 12 | `Mellin` — Mellin-Barnes route, pole table, closed Gamma-quotient forms (7.9, 10.6) | power / Gamma-quotient profile | yes |
| 13 | `Sibling` — Fourier hand-off (sine / cosine, Abel, n-D origin), Laplace (10.8) | order `+-1/2`, radial request origin | yes |
| 14 | `Integral` — defining integral through the IST: Weber-Schafheitlin, Sonine, Lipschitz-Hankel (10.2) | table miss, Bessel-type integral | yes |
| 15 | `Asymptotic` — small-`k` moments, large-`k` expansion, edge rule (7.10.1) | `Moment` kind or an asymptotic wish | yes |
| 16 | `Quadrature` — Ogata, Longman, Levin / Filon, contour rotation (7.13) | pointwise numeric value of an oscillatory integral | yes |
| 17 | `LogGrid` — FFTLog, Siegman, Talman; QDHT / DHT (7.11, 7.13) | `LogGrid`, `Dht` kinds, many `k` | yes |
| 18 | `Numeric` — adaptive fallback with error control (7.14), method choice by the functional-approximation tree | all above `Pass`, or the cost model says cheaper | no (always last in the symbolic wish) |

**Direction-specific entry.** *Forward continuous*: rungs 1-8, then 9, 11-14, 16-18. *Inverse*: the **same engine**: rung 1 over the involution reverse index, then 2-5 (the properties are symmetric, 7.3), 7 (self-inverse: the forward engine applied to the spectrum), 9 (partial fractions in `k**2` then Sonine / Matern rows), 12 (Mellin-Barnes series), 16-18. *Discrete* (`Dht`, `Series`, `LogGrid`): rung 17 or 10 first, then 16 as the pointwise cross-check.

**Order validity (the Hankel-specific gate of rung 1).** The order of a request is checked **before** matching: `Re nu > -1` for the transform to exist (`E16105` otherwise); `nu >= -1/2` for the inversion theorem and the pointwise statement (rule 35; for `-1 < nu < -1/2` the transform exists and Plancherel holds, rule 36, but inversion is **not** claimed pointwise); `nu` complex is accepted only through the Gamma-quotient rows (the kernel `J_nu` is then complex; no real-valued stamps); `J_(-n) = (-1)**n J_n` for integer `n` is used to fold negative integer orders; for non-integer negative orders no folding exists. Symbolic orders (`$param` field) carry a `HanOrder.guard` evaluated by the strict-mode range proof or a run-time guard (opcode `HK_ORDER`, 12.5).

**Reduction measure.** Every `Reduced` step must lower a well-founded measure `mu(request) = (wrapper_depth, node_count, dual_budget_left)` in lexicographic order. The **order-shift rules** change the order by exactly one, but only while consuming one wrapper (`r**2`, `r`, `1/r`, derivative), so `wrapper_depth` decreases at every shift; there is no rule that moves the order without consuming a wrapper (**no oscillation `nu -> nu + 1 -> nu`**). A rung that cannot show a decrease returns `Pass`. This is the *global termination guard*; with it the ladder runs at most `ladder_budget` rung applications (target default 256 per request) before `E16107`. `SelfRecip` is the only rung that can raise `node_count`; it is guarded by `dual_budget_left` (start value 1) and by the requirement that its result be a table hit (7.3).

---

## 7.2 `[TEC]` Convention registry and automatic conversion (Hankel instantiation)

**Definition (Hankel convention `(ca, cb)`, `cb > 0`, weight `w`).** With `c = cb` and `A_f = c * (2*pi)**ca`, `A_i = c * (2*pi)**(-ca)` (so `A_f * A_i = c**2`):

```
forward :  T(k)   = A_f * integral_0^inf f(r) * J_nu(c*k*r) * r dr                    (symmetric weight r dr)
inverse :  f(r)   = A_i * integral_0^inf T(k) * J_nu(c*k*r) * k dk
asymmetric weight (w = 1):  T~(k) = c * integral_0^inf g(r) * J_nu(c*k*r) * sqrt(k*r) dr, g = sqrt(r) f, G = sqrt(k) T   (unitary and self-inverse on L2(dr), rule 38)
```

| label | name (catalog) | `(ca, cb)`, weight | `A_f` | `A_i` | Plancherel `integral abs(T)**2 k dk` | adjoint `T^*` | Bessel operator symbol | convolution (`nu = 0`) |
| :-: | :--- | :--- | :-: | :-: | :--- | :--- | :--- | :--- |
| H-A | symmetric standard (**catalog default**, rules 0, 34) | `(0, 1)`, 0 | `1` | `1` | `integral abs(f)**2 r dr` | `T^(-1) = T` | `-k**2` | `H_0{f ** g} = 2*pi F G` (2-D convolution) |
| H-B | asymmetric, unitary on `L2(dr)` (rules 1, 38) | `(0, 1)`, 1 | `1` (kernel `sqrt(k*r)`) | `1` | `integral abs(g)**2 dr` | `T^(-1) = T` | `-k**2` after the weights | as H-A on `g/sqrt(r)` |
| H-C | cycles, order 0 = 2-D Fourier in ordinary frequency (rule 39) | `(0, 2*pi)`, 0 | `2*pi` | `2*pi` | `integral abs(f)**2 r dr` | `T^(-1) = T` | `-(2*pi*rho)**2` | `T{f ** g} = F G` |
| H-D | 2-D angular radial Fourier (rules 2, 40) | `(1, 1)`, 0 | `2*pi` | `1/(2*pi)` | `(2*pi)**2 integral abs(f)**2 r dr` | `(2*pi)**2 T^(-1) = 2*pi*H_0` | `-k**2` | `T{f ** g} = F G` |
| H-E | general | any `(ca, cb)`, `w` | `cb*(2*pi)**ca` | `cb*(2*pi)**(-ca)` | `(2*pi)**(2*ca) integral abs(f)**2 r dr` | `(2*pi)**(2*ca) T^(-1)` | `-(cb*k)**2` | `T{f ** g} = (2*pi/A_f) F G` |

The table rows reproduce the catalog's own convention rules (0, 1, 2, 34, 38-40) from the single closed formulas above; the registry **derives** every constant instead of storing five copies. General constants (derived once; checked in 17.1 for H-A and H-D): scaling `T{f(alpha*r)}(k) = T(k/alpha)/alpha**2`; Plancherel `integral abs(T)**2 k dk = (A_f/c)**2 integral abs(f)**2 r dr = (2*pi)**(2*ca) integral abs(f)**2 r dr`; Bessel operator `T{Delta_nu f} = -(c*k)**2 T`; adjoint `T^* = (A_f**2/c**2) T^(-1)`.

**Conversion between conventions.** A pair stored in `(ca, cb)` is rewritten into `(ca', cb')` by

```
c = cb' / cb ;   m = A_f' / A_f ;    T'(k') = m * T(c * k')            (substitute the spectral variable, scale the value)
```

(H-A -> H-C: `c = 2*pi`, `m = 2*pi`; H-A -> H-D: `c = 1`, `m = 2*pi`.) The substitution `k -> c*k'` is executed **symbolically on the result expression** with the **radial atom rules** below. The measure of the spectral side is `k dk`, so a radial delta scales with `c**(-2)`, **not** `c**(-1)` as the delta of the Fourier registry (FST 7.2); a conversion that used the 1-D rule would fail the pairing stamp (8.4):

| Atom `u(k)` | `u(c*k')` | Atom | `u(c*k')` |
| :--- | :--- | :--- | :--- |
| `delta(k - a)/k` (spectral ring) | `(1/c**2) delta(k' - a/c)/k'` | `delta(k)/k` (origin) | `(1/c**2) delta(k')/k'` |
| `k**s` | `c**s * k'**s` (`1/k -> (1/c)(1/k')`) | `H(a - k)` | `H(a/c - k')` |
| `e**(-k**2/(4*a))` | `e**(-c**2*k'**2/(4*a))` | `K_0(a*k)` | `K_0(a*c*k')` |
| `J_(nu+1)(a*k)/k` | `(1/c) J_(nu+1)(a*c*k')/k'` | `(a**2 - k**2)**mu H(a - k)` | `c**(2*mu) (a**2/c**2 - k'**2)**mu H(a/c - k')` |
| `H(a - k)/sqrt(a**2 - k**2)` | `(1/c) H(a/c - k')/sqrt(a**2/c**2 - k'**2)` | analytic factor `e**(-a*k)` | `e**(-a*c*k')` |

*Checked numerically in pure Python* (17.4): the Gaussian pair converted H-A -> H-C reads `H_C{e**(-a*r**2)}(rho) = (pi/a) e**(-pi**2*rho**2/a)`, so with `a = pi` it is `e**(-pi*rho**2)` and at `rho = 0.6` the defining integral `2*pi * integral e**(-pi*r**2) J_0(2*pi*rho*r) r dr` gives 0.3227189833 (formula 0.3227189833).

**Radial Fourier equivalence with exact scaling (hand-off interface to the FST).** For a radial `g(abs(x))` in `R**n` and an FST convention `(ca_F, cb_F)` (kernel `e**(i*cb_F*k.x)`, FST 7.2) with `c = abs(cb_F)`, `ka = sqrt(abs(cb_F)/(2*pi)**(1 - ca_F))`, `nu = n/2 - 1`:

```
F_n{g}(k) = ka**n * (2*pi)**(n/2) * (c*k)**(1 - n/2) * H_nu{ r**nu * g }(c*k)          (H_nu = standard H-A, the weight r**(n/2-1) is applied to the profile)
```

(rules 3, 44; `n = 2`: order 0; `n = 3`: order 1/2; `n = 1`: order -1/2; `n = 4`: order 1). The sign of `cb_F` does not matter for a radial function (kernel even in `k`). For angular harmonics: `F_2{f(r) e**(i*m*theta)}(k, phi) = 2*pi*(-i*sgn(cb_F))**m e**(i*m*phi) H_m{f}(c*k)` times `ka**2` (rule 42; the phase `(-i)**m` flips to `i**m` for `cb_F > 0`, from Jacobi-Anger, rule 41). *Checked*: `F_3{e**(-r)}(1) = (2*pi)**(3/2) H_(1/2){r**(1/2) e**(-r)}(1) = 6.2831853072` against the catalog row `8*pi*a/(k**2 + a**2)**2 = 2*pi`; `F_4{e**(-r**2/2)}(1.3) = (2*pi)**2 k**(-1) H_1{r e**(-r**2/2)}(1.3) = 16.9582447725`, exact `(2*pi)**2 e**(-k**2/2) = 16.9582447725` (17.7).

**Weight conversion (H-A <-> H-B).** `g = sqrt(r) f`, `G(k) = sqrt(k) T(k)`: the result expression is multiplied by `k**(1/2)`; atoms are rescaled by the power rule of the table (`delta(k - a)/k -> sqrt(a) delta(k - a)/k` evaluates the factor at the support). Operands of one theorem must share the weight: mixed operands are converted to the request's weight first (`E16104` if a rule is missing).

**Request convention, default and inference.** The convention of a request is, in priority order: an explicit field (`HstConfig.convention`, per-call argument; spelling **PENDING CONVENTION**), a convention annotation in `$eval` text (`H_C{...}`, `H_asym{...}`, `F_2{...}`), the callee's documented convention (`$std::signals` radial transforms: `hankel_cycles` is H-C), a request that arrives as an n-D Fourier request from the FST (H-D / the FST label with `radial_dim = n`), else **H-A**. A convention is **never inferred from numeric values**; `cb <= 0` is `E16104`.

**Discrete conventions.** The QDHT (7.11) works with `S = j_(nu,N+1)`, `r_m = j_(nu,m) R/S`, `k_m = j_(nu,m)/R` in H-A; for H-C the grids carry the factor `1/(2*pi)` on `k`; scale factors of the grid transform are derived from `(A_f, c)` the same way as for the continuous case.

---

## 7.3 `[TEC]` The property application engine: a rewrite system with order tracking and termination

**Wrappers.** A profile expression is parsed (Stage A/B) into a *property chain* around a core. Wrapper kinds and the catalog rules that implement them (leaf ordinals of the single tree; convention H-A shown, orders written explicitly):

| Wrapper `P[g]` | Rewrite `T_nu[P[g]] -> Phi_P(T[g])` | Leaf | Order effect | Condition (7.7) |
| :--- | :--- | :-: | :-: | :--- |
| sum / constant | `a*G + b*H` | 4 | `nu` common | **same order**; common space |
| scale `g(alpha*r)`, `alpha > 0` | `G(k/alpha)/alpha**2` | 5, 59, 194 | `nu` | `alpha > 0`; strip `sigma -> alpha*sigma` |
| `r**2 g` | `-(G'' + G'/k - nu**2 G/k**2)` = minus the Bessel operator in `k` | 52 | `nu` | `r**2 g` in the window |
| raise `r g` | `H_(nu+1){r g}(k) = -k**nu d/dk (k**(-nu) G_nu(k))` | 51 | `nu -> nu + 1` | `r g` transformable |
| lower `r g` | `H_(nu-1){r g}(k) = k**(-nu) d/dk (k**nu G_nu(k))` | 51 | `nu -> nu - 1` | validity `Re (nu - 1) > -1` |
| `g/r` | `(k/(2*nu)) (H_(nu-1){g} + H_(nu+1){g})`, `nu != 0` | 50 | `nu -+ 1` pair | `g/r` transformable |
| `g'` | `(k/(2*nu)) ((nu - 1) H_(nu+1){g} - (nu + 1) H_(nu-1){g})` (checked by integration by parts and `J_nu' = (J_(nu-1) - J_(nu+1))/2`; `nu = 1`: `-k H_0{g}`, rows 176, 178) | 50, 176 | pair | boundary term `r g J_nu -> 0` |
| derivative-shift | `H_nu{r**(nu-1) (r**(1-nu) g)'} = -k H_(nu-1){g}`; `H_nu{r**(-nu-1) (r**(nu+1) g)'} = k H_(nu+1){g}` | 7 | `nu -> nu -+ 1` | powers equal the order |
| `g' + g/r` | `k H_1{g}` at `nu = 0` (radial divergence) | 177 | `0 -> 1` | boundary |
| **Bessel operator** `Delta_nu g = g'' + g'/r - nu**2 g/r**2` | `-k**2 G_nu(k)`; iterated `(-k**2)**m G_nu` | 6, 62, 192 | `nu` | **boundary term** (below) |
| radial Laplacian `Delta_d g = g'' + (d-1) g'/r` | with `nu = d/2 - 1`, `g_w = r**nu g`: `-k**2 G_nu` | 63 | `nu = d/2 - 1` | as above |
| fractional Laplacian / Riesz | multiplier `k**(2*s)` / `k**(-alpha)` after the `r**(d/2-1)` weight | 64 | `nu = d/2 - 1` | `s`, `alpha` in the window of the multiplier |
| Parseval (property request) | `integral f conj(g) r dr = integral F conj(G) k dk` | 8, 60, 61 | same order | `L2(r dr)` |
| self-reciprocal | `H_nu f = (+-1) f(k)`, eigen flag | 53, 195-197 | `nu` | `L2`, Laguerre-Gauss form (below) |
| convolution / product | **no diagonal form** except `nu = n/2 - 1`; see 7.5 | 9, 65-69 | — | 7.5 |

**Boundary-term condition of the Bessel operator rule.** `H_nu{Delta_nu g} = -k**2 G_nu` holds when `B(r) = r (g'(r) J_nu(k*r) - k g(r) J_nu'(k*r)) -> 0` at `r = 0` and at `infinity`: with `g = O(r**alpha)` at 0 the condition is `alpha > -nu`; at infinity `g` and `g'` must decay faster than `r**(-1/2)`. When the condition fails (`g(R) != 0` on a finite interval) the **finite-Hankel rule** carries the explicit boundary term (rule 206, 7.8); otherwise `E16105`. *Checked* (17.7): `g = e**(-a*r**2)`, `nu = 0`, `a = 0.7`, `k = 1.2`: `H_0{g'' + g'/r} = -0.6150111770`, `-k**2 F_0(k) = -0.6150111770`.

**Self-reciprocal functions.** The functions `r**nu e**(-r**2/2) L_n^(nu)(r**2)` are eigenfunctions of `H_nu` with eigenvalue `(-1)**n` (rule 53; row 116); with a scale `alpha` the scale rule gives `H_nu{f(alpha*r)} = (-1)**n alpha**(-2) f(k/alpha)`. `H_nu{1/r} = 1/k` for every `nu > -1` (Abel sense, rule 196; the power row at `mu = 0`: `2**0 Gamma((nu+1)/2)/(k Gamma((nu+1)/2))`). The `SelfRecip` rung tests the eigen flag by three deterministic sample points (`k = r`) and, on success, **returns the profile expression with the variable renamed** (a constant-time result, stamp `Symmetry` plus one quadrature). *Checked*: `nu = 0, n = 1`: `H_0{e**(-r**2/2)(1 - r**2)}(1.2) = 0.2141709926`, `-e**(-k**2/2)(1 - k**2) = 0.2141709926`.

**Algorithm (deterministic normal form).**

```
transform(node, nu, conv):                                    # returns TecResult
    n <- canonicalize(node)                                   # merges nested scales: g(a1*(a2*r)) -> g((a1*a2)*r); folds r**p * r**q
    if order_invalid(nu): return Error(E16105)
    if table_hit(n, nu):  return instantiate(hit, conv)       # rung 1, with convention conversion (7.2)
    for W in NORMAL_ORDER:                                    # sum, constant, scale, weight/raise/lower, operator, derivative, product
        if outermost_wrapper(n) is W:
            children <- transform(child_i, nu_i, conv) for each operand of W   # orders nu_i given by the rule (nu, nu +- 1)
            return compose(Phi_W, children)                   # includes order, space, type, region, window, flags (7.6, 7.7)
    if duality_budget > 0 and reverse_probe_hit(n, nu):       # n is a transform-side catalog expression at the same order: rung 7
            return involute(reverse_probe_hit(n, nu)); duality_budget <- duality_budget - 1
    return Pass
```

**Termination and determinism.** Let `d(n)` be the number of wrapper nodes on the longest root-to-leaf path and `|n|` the node count. Every non-involution rule replaces a node by calls on its operands, each strictly smaller in `(d, |n|)` (a scale wrapper loses one level; an order-shift rule consumes the wrapper that causes it; a Bessel operator is one wrapper), so the loop is finite with at most `|n|` rule applications. **Involution** is applied at most once on any root-to-leaf path and only when the reverse probe returns a *table hit* (`d = 0`); the potential `Pi = 2*d + duality_budget` decreases at every step, which excludes `H, H, H, ...` ping-pong (`H_nu H_nu f = f` would otherwise cycle). **Confluence**: scale commutes with the power weights (`(r**p g)(alpha r) = alpha**p r**p g(alpha r)`) and with the Bessel operator (`Delta_nu[g(alpha r)] = alpha**2 (Delta_nu g)(alpha r)`, checked symbolically); the order-shift rules of 51 and 7 are the two directions of one recurrence family and their compositions agree through the Bessel recurrences (`k**nu d/dk k**(-nu)` followed by `k**(-nu-1) d/dk k**(nu+1)` is the Bessel operator in `k`). The engine fixes `NORMAL_ORDER` (sum, constant, scale, weight/raise/lower, Bessel operator, derivative, product), so the derivation and the **trail are unique** and independent of lane count.

*Worked chain* (17.2): `r*exp(-3*(2*r)**2)` at order 1 is `weight-free scale( r e**(-3 r**2) )`: the scale rule with `alpha = 2` composes with the row `r**nu e**(-a r**2)` (`nu = 1`, `a = 3`) to `(1/2)(1/4)(k/2)/36 e**(-k**2/48) = k/576 e**(-k**2/48)` (the fused row with `a = 12` gives the same: two derivations, one answer).

---

## 7.4 `[TEC]` Pair lookup by regex flat line

Forward: the canonical profile text (constants parameterised, order separate) is hashed (FNV-1a, 32 bit) and probed in the PHF; the leaf's `DomainGuard`, **order guard** and convention label are then checked; the leaf's result program is instantiated with the bound constants and **converted** (7.2). Inverse: the canonical transform-side text is probed in the involution reverse index (6.9) with the order, then in the forward PHF. When the key probe fails but the head belongs to the fusion-trigger set, the flat line of the node is run through the `flat-*`/`chain-*` shards (6.4). Rules for the lookup:

- A leaf whose guard fails is **not** a hit: a fixed-order row (`nu = 0`) is not a hit at `nu = 1`; `e**(-a*r**2)` at order 1 uses row 83 (the `I_0 - I_1` form) and at a general order the `1F1` row (7.5.1); `r**(mu-1)` outside the window re-routes to the continued power row (7.6).
- **Constants are parameters**: `a`, `b`, `r_0`, `mu`, `n` are bound by the matcher; a leaf with a *literal* (`e**(-r**2/2)` eigen rows, `1/r`, `(2*J_1(a*r)/(a*r))**2`'s `2`) matches that literal only.
- **Duplicates** (5.4) resolve by order and then by identity: rows stated twice (7 groups) must have equal results; two rows with the same profile text and different orders are not duplicates.
- **Cost**: `O(1)` per probe, at most two probes (CHD), the shard run only on fusion-trigger nodes.

---

## 7.5 `[TEC]` Composite recognition, the convolution question and special-function unification

```
recognise(S, nu):                                              # S: expression, returns a derivation or Pass
    terms <- split_sum(S)                                       # Linearity; each term is planned independently, in parallel; orders must agree
    for term in terms:
        c, core <- extract_constants(term)
        core <- merge_algebra(core)                             # exp(Q1)*exp(Q2) -> exp(Q1+Q2); r**p * r**q; (a**2 - r**2)**m * H
        loop (measure-decreasing, <= peel_budget):              # peel wrappers in NORMAL_ORDER (7.3) until a core is reached
            if table_hit(core, nu) or special_core(core, nu): break     # Gaussian, Bessel-Gauss, Sonine, Matern, Laguerre-Gauss
            peel one wrapper; if none applies: Pass
        record chain
```

Recognition cases (each is a `RegexFusion` family of 6.4, verified structurally):

| Case | Recognised as | Result |
| :--- | :--- | :--- |
| `catalog_f(alpha*r)` | scale chain | `F(k/alpha)/alpha**2` (converted) |
| `r**p * g(r)` | power weight (`p = 1, 2`) or table row with `r**nu` | order raise / minus the Bessel operator in `k` (7.3); `r**p` equal to the order is a **row**, not a wrapper |
| `exp(-a*r**2) * besselj(nu, b*r)` | Bessel-Gauss | `(1/(2a)) e**(-(k**2+b**2)/(4a)) I_nu(b*k/(2a))` (the order of the factor equals the request order; for `nu = 1` the same row) |
| `g(r) * g(r)` (equality marker) | square | closed **squared-jinc row** `(2 J_1(a r)/(a r))**2` (`nu = 0`), else the 2-D radial product theorem at `nu = 0`: `(1/(2*pi)) F ** G` |
| `g(r) * h(r)` (no marker), `nu = 0` | 2-D radial product theorem | `(1/(2*pi)) (F ** G)(k)`: the 2-D convolution of the radial transforms; two jinc factors of radii `a`, `b` give the **lens (overlap) area** of two discs: `(1/(2*pi a b)) A_lens(a, b; k)` (17.3) |
| `g(r) * h(r)`, `nu != 0` | **no rule**: `E16102` with the diagnostic below, or the numeric ladder if allowed | the product of radial profiles at order `nu != 0` has no closed convolution form in the catalog |
| `conv_h(g, h)`, `integrate(g(sqrt(x**2+y**2-2*x*y*cos(t)))..)` | Hankel convolution (Delsarte translation) | see below |
| `ring(a) ... F(k)` i.e. `J_nu(a*k) F_nu(k)` | generalised translation `T_a f` | `H_nu{T_a f} = j_nu(a k) F_nu(k)` up to the normalisation of rule 66 |
| `add(K, K)`, `add(S, K)` | linearity | termwise, **same order**; **no split** if the sum's transformability differs from its parts' (7.7) |
| `H(a - r) * r**nu * (a**2 - r**2)**mu` | Sonine second integral | `2**mu Gamma(mu+1) a**(nu+mu+1) J_(nu+mu+1)(a*k)/k**(mu+1)` |

**Why there is no simple convolution theorem, and what the engine states.** The Hankel transform has **no translation theorem** (the kernel `J_nu(k*r)` does not satisfy `J_nu(k*(r - s)) = J_nu(k*r) J_nu(k*s)`-type addition in the radial variable); the product addition formula is the **Gegenbauer / Bessel product formula** (rule 66) `j_nu(kx) j_nu(ky) = c_nu integral_0^pi j_nu(k sqrt(x**2+y**2-2xy cos t)) sin(t)**(2*nu) dt`, with `j_nu(z) = 2**nu Gamma(nu+1) J_nu(z)/z**nu` and `c_nu = Gamma(nu+1)/(sqrt(pi) Gamma(nu+1/2))`, which defines the **Delsarte generalised translation** `T_y f` (rule 65) and the **Hirschman convolution** `(f # g)(x) = integral (T_x f)(y) g(y) y**(2*nu+1) dy` (rule 67) with the **normalised** transform `F~(k) = integral f(r) j_nu(k r) r**(2*nu+1) dr = 2**nu Gamma(nu+1) k**(-nu) H_nu{r**nu f}(k)` (derived from the definitions) and the exact product theorem `(f # g)~ = F~ G~`. Consequences, all used by the engine:

1. the **product of two order-`nu` Hankel transforms** `F_nu G_nu` is *not* the transform of `f # g` unless `nu = 0`: in terms of the profiles `f~ = r**(-nu) f`, `g~ = r**(-nu) g`, `F_nu G_nu = k**(2*nu)/(2**nu Gamma(nu+1))**2 * (f~ # g~)~` (factor `k**(2*nu)` is `1` only at `nu = 0`);
2. the Hirschman convolution is the **radial convolution in `R**n` with `n = 2*nu + 2`** (Gegenbauer weight `sin(t)**(2*nu)`): an actual ordinary convolution of radial functions when `2*nu` is an integer `>= -1`, namely `nu = n/2 - 1` (`n = 1` cosine, `n = 3` spherical, `n = 2` planar). There, by the radial Fourier equivalence (7.2), `H_nu{r**nu (f *_n g)}(k) = (2*pi)**(n/2) k**(-nu) H_nu{r**nu f} H_nu{r**nu g}` (checked for `n = 2`, rule 9: `H_0{f ** g} = 2*pi F_0 G_0`; for `n = 3` and Gaussians: both sides `(2*pi)**(3/2) k**(1/2) e**(-k**2)`);
3. at `nu = +-1/2` the rule reduces to the sine / cosine convolution of the FST ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) rungs for `Sine` / `Cosine`) applied to `sqrt(r) f` (hand-off 10.8);
4. for every other order no diagonal convolution exists; a request such as `ihankel(hankel(f, r, k, order=1) * hankel(g, r, k, order=1), k, r, order=1)` is `E16102` (**`HankNoDiagonalConvolution`** detail) unless `allow_numeric_fallback` is set, in which case the planner evaluates the **explicit Delsarte double integral** on a quadrature grid (7.13). The generalised-translation form itself is a legitimate request (`conv_h`) and is planned.

*Checked* (17.8): `nu = 0`, `f = g = e**(-r**2/2)`, `x = 1.2`: `(f # g)(x) = integral (T_x f)(y) g(y) y dy = 0.3488381671` by the Delsarte quadrature against the closed form `e**(-x**2/4)/2 = 0.3488381630`; `H_0{f # g}(1) = F_0(1) G_0(1) = e**(-1) = 0.3678794412`.

### 7.5.1 Special-function unification: the Hankel families

Closed forms of the special pairs are not matched row by row when the parameters are shifted or scaled: the profile is **unified onto one of five parametric families**, whose result is a Gamma-quotient / hypergeometric symbol (the same normal form the MST unifier produces for `M[f](2 - s)`, 10.6); the catalog rows are the *special cases* (the engine checks that unification reproduces them: build-time test 18.4).

| Family | Profile (`f`) | Result at order `nu` | Special cases (catalog) |
| :--- | :--- | :--- | :--- |
| **U1 Gaussian-power** | `r**(mu-2) e**(-a r**2)` | `k**nu Gamma((nu+mu)/2)/(2**(nu+1) a**((nu+mu)/2) Gamma(nu+1)) * 1F1((nu+mu)/2; nu+1; -k**2/(4a))`, `Re (nu+mu) > 0` (row 150) | `mu = nu + 2`: weighted Gaussian `k**nu/(2a)**(nu+1) e**(-k**2/(4a))` (`1F1(b; b; x) = e**x`); `mu = 2`, `nu = 0`: Gaussian; `mu = 2`, `nu = 1`: `(sqrt(pi) k/(8 a**(3/2))) e**(-k**2/(8a)) (I_0 - I_1)(k**2/(8a))` (row 83); Laguerre-Gauss by the Kummer polynomial case |
| **U2 exponential-power** | `r**mu e**(-a r)` | `(k/2)**nu Gamma(nu+mu+2)/(a**(nu+mu+2) Gamma(nu+1)) * 2F1((nu+mu+2)/2, (nu+mu+3)/2; nu+1; -k**2/a**2)`, `Re (nu+mu) > -2` (row 151) | `mu = 0`, `nu = 0`: `a/(k**2+a**2)**(3/2)` (row 18); `mu = 1`, `nu = 0`: `(2a**2 - k**2)/(k**2+a**2)**(5/2)` (row 145); `mu = nu`: `2a(2k)**nu Gamma(nu+3/2)/(sqrt(pi)(k**2+a**2)**(nu+3/2))` (row 121) |
| **U3 Sonine-Weber** | `r**nu (a**2 - r**2)**mu H(a - r)` | `2**mu Gamma(mu+1) a**(nu+mu+1) J_(nu+mu+1)(a k)/k**(mu+1)` (rule 76, row 129) | disc, truncated power, parabolic disc, Zernike pieces `r**nu (1 - r**2)**n` |
| **U4 algebraic-Matern** | `r**nu (r**2 + a**2)**(-mu-1)`; `r**mu K_(nu-mu)(a r)` | `a**(nu-mu) k**mu K_(nu-mu)(a k)/(2**mu Gamma(mu+1))` (row 137); `2**mu Gamma(mu+1) a**(mu-nu) k**nu/(k**2+a**2)**(mu+1)` (row 145) | `(r**2+a**2)**(-1)`: `K_0`; `(r**2+a**2)**(-3/2)`: `e**(-a k)/a`; `K_0(a r)`: `1/(k**2+a**2)`; Matern covariance (rule 79) |
| **U5 Bessel-power / Weber-Schafheitlin** | `J_mu(a r) r**(-s)` | discontinuous at `k = a`: `Gamma` quotient times `2F1` in `(k/a)**2` or `(a/k)**2` (rules 73, 74; rows 112-117, 160-167) | jinc `J_(nu+1)(a r)/r -> k**nu a**(-nu-1) H(a - k)`; `J_(nu-1)(a r)/r -> a**(nu-1) k**(-nu) H(k - a)`; `J_nu(a r)/r**2 -> (1/(2 nu))(min/max)**nu` |

**Parameter unification procedure** (Gamma-quotient route): read `M[f](2 - s)` as a product of Gammas (MST hand-off `MstUnifier.unify`), combine with `M[J_nu](s) = 2**(s-1) Gamma((nu+s)/2)/Gamma(1+(nu-s)/2)`, cancel equal Gamma factors (the cancellation that turns `1F1` into an exponential), and evaluate by closing the Mellin-Barnes contour (7.9); the family is recognised by the pair of pole families. *Checked* (17.2, 17.6): U1 at `nu = 1`, `a = 0.5`, `k = 1.1`: `1F1` form 0.4431781325, row 83 form 0.4431781325, defining integral 0.4431781325; U1 at `nu = 0`, `mu = 3` (profile `r e**(-r**2)`), `k = 1.5`: 0.1759633160 both; U2 at `nu = 0`, `mu = 1`, `a = 1`, `k = 0.6`: `2F1` form 0.7603202845 = row 145 = 0.7603202845 (quadrature 0.7603202845).

---

## 7.6 `[TEC]` Distribution-valued transforms, powers and Abel regularisation (Hankel instantiation)

**Result type.** Every `TecResult` carries `value_type` (`Function`, `Distribution`, `Measure`, `Series`), a **singular set** (rings `k = a` with weight `1/k`, the origin `k = 0`, the window edge) and the space of 7.7 (TEC 7.6). **Atoms** (H-A, weight `r dr`): `delta(r - r_0)/r <-> J_nu(k r_0)` (rule row 10; for `r_0 -> 0+`: `1` at `nu = 0`, `0` for `nu > 0`); `J_nu(a r) <-> delta(k - a)/k` (closure, rules 72, row 24, 111); `delta(r)/r <-> 1` at `nu = 0` (rule 70; the 2-D delta is `delta(r)/(2 pi r)`); `1/r <-> 1/k` for every `nu > -1`; the radial convolution with a ring is the **generalised translation** (7.5).

**Powers and the window.** `r**(mu-1) <-> 2**mu Gamma((nu+mu+1)/2)/(Gamma((nu-mu+1)/2) k**(mu+1))` inside the window `-nu - 1 < Re mu < 1/2` (row 15, Abel sense at the upper end). Outside the window the **continuation is an attribute** of the result, as in the MST (`HanRegionExt.conv = 3`, `HanWindow.kind = 3`), not a separate space: the Gamma ratio is meromorphic in `mu`; it has **poles at `mu = -nu - 1 - 2 n`** (the profile `r**(-nu-2-2n)` makes the integral diverge logarithmically at 0: the engine reports the pole, never evaluates it) and **zeros at `mu = nu + 1 + 2 n`**, i.e. for the profiles `r**(nu+2n)` the formal transform vanishes on `k > 0` and is a distribution **supported at `k = 0`** (reported as `Regularised` with singular set `{0}`; for example `H_0{1} = delta(k)/k`). A power row is never extended by plugging `mu` into the formula without this bookkeeping.

**Operation legality** (the rule that prevents invented answers):

| Operation | Defined when | Otherwise |
| :--- | :--- | :--- |
| `smooth * u` | smooth factor polynomially bounded with its derivatives and `u` a radial tempered distribution | — |
| `delta(r - r0)/r * phi(r)` | `phi` smooth at `r0`: `phi(r0) delta(r - r0)/r` | `E16102` if `phi` is singular at `r0` |
| product of two singular radial distributions | disjoint singular supports (rings at different radii) | `E16102`: `delta(r - a)/r * delta(r - a)/r`, `J_nu(a r) * delta(r - a)/r`-type |
| `u` ring `conv` `f` (generalised translation) | `f` radial `L1(r**(2 nu+1) dr)`-type with the translation kernel integrable | via the product theorem of 7.5 only |
| pointwise evaluation of a `Distribution` | never | `E16105`: only pairing with a test function or evaluation of its regular part with the singular set reported |
| sum | always, singular sets union, **orders must agree** | — |

**Regularisation (rung 11).** For `f` locally integrable of polynomial growth with a decay below the conditional threshold the transform exists in the radial tempered space and equals `lim_(eps -> 0+) H_nu{f e**(-eps r)}` (Abel) or the Gauss limit; for catalog rows the limit is evaluated in closed form with `integral_0^inf e**(-eps r) J_nu(k r) dr = (1/k) (sqrt(1 + (eps/k)**2) - eps/k)**nu / sqrt(1 + (eps/k)**2)` (row 159, scaled) `-> 1/k`. *Checked* (17.3): `nu = 0`, `k = 2`, `eps = 0.0125`: quadrature 0.4999902321, closed form 0.4999902347, limit `1/k = 0.5`. Profiles with **exponential growth** (`e**r`, `cosh r`) have no Hankel transform: `E16102` with a note recommending the modified (`I_nu`) kernel (rule 231) or the Laplace engine. `sin(a*r)/r` and `cos(a*r)/r` (rows 22, 23) are conditionally convergent: `H(a - k)/sqrt(a**2 - k**2)` and `H(k - a)/sqrt(k**2 - a**2)`, Abel typed, integrable singularity at `k = a` reported.

**Test-function pairing** (the distribution stamp, 8.4): `<H f, phi> = <f, H phi>` with the deterministic family of **Laguerre-Gauss eigenfunctions** `k**nu e**(-k**2/2) L_n^(nu)(k**2)` (self-reciprocal with eigenvalue `(-1)**n`, so the right side is `(-1)**n <f, phi>` exactly) and one **non-eigen** function (a Gaussian `e**(-s k**2/2)`, `s` from the seed) to expose normalisation defects; weights `k dk` / `r dr` are part of the pairing.

---

## 7.7 `[TEC]` Region and convergence tracking: spaces, windows, decay (Hankel instantiation)

**Existence conditions** (computed from the r-side exponents `alpha_r0`, `beta_rinf` of `HanRegionExt`, supplied by limits hand-offs; order `nu`):

| Space (`conv`) | Condition | Facts recorded |
| :--- | :--- | :--- |
| `L1(r dr)` (rule 37) | `alpha_r0 > -2`, `beta_rinf > 2` | `F_nu` bounded, continuous, `F_nu(k) -> 0` (Riemann-Lebesgue), `F_nu(0) = integral f r dr` for `nu = 0`, `0` for `nu > 0`, `abs(F_nu) <= ‖f‖_1` for `nu >= 0` (for `-1 < nu < 0` the transform may be unbounded like `k**nu` at `k -> 0`) |
| absolute against `J_nu` | `alpha_r0 > -nu - 2`, `beta_rinf > 3/2` (since `abs(J_nu(k r)) ~ (k r)**(-1/2)`) | the defining integral converges absolutely for each `k > 0` |
| conditional | `alpha_r0 > -nu - 2`, `beta_rinf > 1/2`, `f` eventually monotone (or `sqrt(r) f` of bounded variation) | Dirichlet-test convergence; error control by Longman / Levin (7.13) |
| `L2(r dr)` (rule 36) | `alpha_r0 > -1`, `beta_rinf > 1` | Plancherel: `integral abs(F)**2 k dk = (2 pi)**(2 ca) integral abs(f)**2 r dr`; energy identity available |
| Abel (`3`) | power-law rows near the window end, `sin(a r)/r`, `(r**2 + a**2)**(-1/2)` | typed `Regularised`; transform defined as the `eps -> 0` limit |
| inversion (rule 35) | `nu >= -1/2`, `f` piecewise smooth, `integral abs(f) sqrt(r) dr < inf` | `(f(r+) + f(r-))/2` at jumps |

For a pure power `f = r**(mu-1)` these reduce to the window `-nu - 1 < Re mu < 1/2` (`alpha_r0 = mu - 1 > -nu - 2`, `beta_rinf = 1 - mu > 1/2`). Forward propagation of the exponents through the wrappers (8.1): sum `min`/`min`; scale unchanged; `r**p f`: `(alpha + p, beta - p)`; `f/r`: `(alpha - 1, beta + 1)`; `f'` (smooth): `(alpha - 1, beta + 1)`; Bessel factor `J_mu(b r)`: `(alpha + mu, beta + 1/2)`; Bessel operator: `(alpha - 2, beta + 2)`; the cosine/sine-type oscillating factor leaves `beta + 1/2` only for the *bound*, not for the decay of the integrand.

**Decay and smoothness duality** (rules 56-58; records `decay_k`, `smooth_f`): a profile with the small-`r` expansion `f ~ sum c_n r**n` has `F_nu(k) ~ sum c_n 2**(n+1) Gamma((nu+n+2)/2) / (Gamma((nu-n)/2) k**(n+2))`; the **vanishing terms** are those with `(nu - n)/2` in `{0, -1, -2, ...}`, i.e. `n = nu + 2j`: the powers `r**(nu+2j)` are the *smooth* ones for order `nu` and give no algebraic tail (rule 58: at `nu = 0` only the **odd** powers contribute, so a smooth even profile has `F_0` decaying faster than any power). The leading non-vanishing power `n_0` gives `decay_k = n_0 + 2`. **Edge rule** (derived from the rows `H(a - r)`, `(a**2 - r**2)**mu H(a - r)`, `J_(mu+1)(a k)/k**(mu+1)` and checked on rows 13, 128, 199): a boundary singularity `(a - r)**mu` at a finite radius gives the oscillatory tail `k**(-mu - 3/2)` (disc `mu = 0`: `k**(-3/2)`; `(1 - r**2)`: `k**(-5/2)`, row 199; `(a**2 - r**2)**2`: `k**(-7/2)`).

**Analytic strip and support.** `f = O(e**(-sigma r))` gives `k**(-nu) F_nu(k)` analytic in `abs(Im k) < sigma` (centred, even: `TecRegion.strip_sigma = sigma`, the core's `min` rule applies to sums); Gaussian decay or compact support gives `sigma = +inf` (entire function of exponential type, disc rows `J_(nu+1)(a k)/k**...`); algebraic decay gives `sigma = 0` (rational profiles: `K_0(a k)` is singular at `k = 0` as a function of `k**2`). The **band-limited / radius-limited duality** (a nonzero `f` and `F_nu` cannot both have compact support) is used as a consistency check by the stamp.

**Sums and the order.** The engine checks the sum's transformability, not just the parts': a sum of profiles with the **same order** and different exponents takes the **intersection** of the conditions; a sum whose total is in `L1(r dr)` but whose parts are only Abel-typed is planned as the total. A request that adds results of different orders is `E16102` (the sum would mix `H_0 f` and `H_1 g`).

---

## 7.8 Finite Hankel transforms and Fourier-Bessel / Dini series (the exact discrete analogue)

**Request kinds.** `Series` of `f` on `(0, R)`: Dirichlet (`J_nu(j_(nu,m) r/R)`, `j_(nu,m)` the positive zeros of `J_nu`), Neumann and Robin (Dini: roots of `kappa J_nu'(kappa R) + h J_nu(kappa R) = 0`; the Neumann case at `nu = 0` adds the root `kappa = 0` with norm `R**2/2`, rules 202-203); analysis `c_m = 2/(R**2 J_(nu+1)(j_(nu,m))**2) integral_0^R f J_nu(j_(nu,m) r/R) r dr` (rules 200, 205) and synthesis `f = sum c_m J_nu(j_(nu,m) r/R)` (convergence to the midpoint for `nu >= -1/2`, rule 204, with boundary behaviour at `r = R` depending on `f(R)`). Orthogonality `integral_0^R J_nu(j_m r/R) J_nu(j_n r/R) r dr = (R**2/2) J_(nu+1)(j_m)**2 delta_(mn)` (rule 201) gives the **Parseval identity** `integral_0^R abs(f)**2 r dr = sum (R**2/2) J_(nu+1)(j_m)**2 abs(c_m)**2` used by the stamp. **Finite Hankel of the Bessel operator**: `H_(nu,fin){Delta_nu f}(m) = -(j_m/R)**2 F_m + j_m J_(nu+1)(j_m) f(R)` (rule 206): the boundary term carries the Dirichlet data. The expansion rows 238-244 (`1 - r**2`, `1`, `r**nu`, `r**nu (1 - r**2)`) and the norms are table leaves: *checked*: `sum_(m<=400) 8 J_0(j_m r)/(j_m**3 J_1(j_m))` at `r = 0.3` is `0.9099999965` (exact `0.91`); the series for `1` at `r = 0.3` is `0.99861` with 400 and `0.99930` with 800 terms (conditional, error `~ 1/N`, as the catalog states).

**Coefficient decay (measured, with a catalog observation).** For `f` smooth on `[0, 1]`, `nu = 0`, the *measured* coefficient rates are (|`c_m`| times the power): `f = 1`: `m**(1/2) c_m -> 1.417`; `f = 1 - r**2`: `m**(5/2) c_m -> 0.579` (exact leading `8 sqrt(pi/2)/pi**(5/2) = 0.573`); `f = (1 - r**2)**2`: `m**(5/2) c_m -> 1.157`; `f = 1 - r` (odd power at 0): `m**2 c_m` about `0.30` (rising slowly). The catalog's statement "decay like `m**(-3/2)` for `f(R) = 0`, `m**(-1/2)` for `f(R) != 0`" (rule 237) is confirmed for `f(R) != 0` and **not** for `f(R) = 0` (`m**(-5/2)` when `f` is smooth and even at 0 and `Delta f(R) != 0`, faster by `m**(-2)` for each further vanishing of `Delta**j f` at `R`; `m**(-2)` when `f` has an odd power at 0): the engine uses the measured rates and reports the discrepancy (18.6). The decay feeds the truncation bound of the series (error of the partial sum) and the choice of `N`.

The Fourier-Bessel series is the **only exact finite-dimensional diagonalisation** of the Bessel operator on a disc and is the transform used for axisymmetric PDEs on discs (rows 252, 302, 10.9). Cost model: analysis is a matrix-vector product `O(N M)` (`N` coefficients, `M` radial quadrature points) with the Bessel table `J_nu(j_m r_i/R)` cached by `(nu, N, M, R)`; the QDHT (7.11) is the `M = N` case with Bessel-zero nodes in `r`.

---

## 7.9 The Mellin-multiplier form and Mellin-Barnes

The Hankel transform is a **Mellin multiplier** (rules 54, 55): `M[F_nu](s) = M[J_nu](s) * M[f](2 - s)` with `M[J_nu](s) = 2**(s-1) Gamma((nu+s)/2)/Gamma(1 + (nu-s)/2)` in the common strip `(-nu, 3/2) intersect (2 - beta, 2 - alpha)` (`(alpha, beta)` the Mellin strip of `f`), and `F_nu(k) = (1/(2*pi*i)) integral_(c - i inf)^(c + i inf) M[J_nu](s) M[f](2 - s) k**(-s) ds`. The HST uses it for: (i) **closed forms** of Gamma-quotient profiles (the unification of 7.5.1: cancel Gammas, close the contour); (ii) **asymptotics** (7.10.1: poles of `M[J_nu](s)` on the left give the small-`k` series `k**(nu+2j)`, poles of `M[f](2 - s)` give the large-`k` terms, and the zeros of `1/Gamma(1 + (nu - s)/2)` kill the vanishing terms of rule 57); (iii) **numerics** (FFTLog is the discretisation of this line integral, 7.13); (iv) the **strip bookkeeping**: the Mellin strip of the result must equal the intersection above, the consistency check of 8.4. *Checked* (17.6): `f = r**nu e**(-r**2/2)`, `nu = 1/2`, `s = 0.7`: `M[F_nu](s) = 2**((s+nu)/2 - 1) Gamma((s+nu)/2) = 1.1285966811` and the right-hand side `M[J_nu](s) M[f](2 - s) = 1.1285966811` (the Gamma factors cancel exactly); and the **line integral** itself, `f = e**(-r**2/2)`, `nu = 0`, `k = 1.3`, line `c = 1`, trapezoid step `h = 0.05` over `abs(t) <= 60` with a Lanczos complex Gamma: `0.4295573582` against `e**(-k**2/2) = 0.4295573582` (the integrand decays like `e**(-pi abs(t)/4)`, so the trapezoid rule is spectrally accurate). At `q = 0` the kernel `M[J_nu](1 + i t)` has **unit modulus** (checked at `t = 3`: `1.0`), which is why FFTLog at zero bias is unitary.

---

## 7.10 Asymptotics, and the inversion ladder

### 7.10.1 Small-`k` and large-`k` expansions (`Moment` requests)

- **Small `k`** (rule 56): `F_nu(k) = sum_(m >= 0) (-1)**m (k/2)**(2m+nu)/(m! Gamma(m+nu+1)) integral f r**(2m+nu+1) dr`, valid when all moments exist (the leading coefficient is the `(nu+1)`-st moment); the moment integrals are IST / residue-engine requests (`integral_0^inf f r**(2m+nu+1) dr` is a Mellin value `M[f](2m+nu+2)`). Rows 187-189: `F_0(0) = 1/a**2` for `e**(-a r)`; `a**2/2` for the disc; `(1/(2a))(1 - k**2/(4a) + k**4/(32 a**2) - ...)` for the Gaussian.
- **Large `k`** (rule 57) with the **vanishing-term rule** and the **edge rule** of 7.7: the engine returns the first `asym_order` non-vanishing terms **with the remainder exponent** (the next non-vanishing power) or types the result `Formal`. *Checked* (17.5): `f = e**(-a r)`, `a = 1`, `k = 20`, `nu = 0`: exact `a/(k**2+a**2)**(3/2) = 1.2453271e-4`, leading term `a/k**3 = 1.25e-4` (rel. diff `3.7e-3`), two terms `a/k**3 - 1.5 a**3/k**5 = 1.2453125e-4` (rel. diff `1.2e-5`; the coefficient `-1.5` is `c_3 * 2**4 Gamma(5/2)/Gamma(-3/2)` with `c_3 = -a**3/6`).
- **Converse direction** (singular behaviour of `F_nu` determines the small-`r` or large-`r` behaviour of `f`): by the same Mellin hand-off, with the self-reciprocity swapping roles.

### 7.10.2 The inversion ladder

| # | Route | Applies when | Notes |
| :-: | :--- | :--- | :--- |
| 1 | **Table / involution reverse index** (6.9) | transform-side catalog text at the same order | the pair is read right-to-left; stamp `Tabulated` |
| 2 | **Properties** (7.3) | scale, weight, operator wrappers on a spectrum | the rules are symmetric (`H_nu` is an involution), so the same rewrite engine runs |
| 3 | **Self-inverse**: the forward engine on the spectrum with the inverse constant `A_i` | any spectrum the forward ladder can transform | constant-factor conversion only (7.2); *the* default inversion |
| 4 | **Partial fractions in `u = k**2`** then Sonine / Matern rows | rational spectra `k**nu P(k**2)/Q(k**2)` | `1/(k**2 + a**2)**(mu+1)` terms give `K_(nu-mu)(a r) r**mu` (row 145); partial-fractions hand-off (10.4) |
| 5 | **Contour rotation** (residue engine) | `F` meromorphic with decay | `J_nu = (H_nu^(1) + H_nu^(2))/2`, rotate each part to the imaginary axis: `K_nu`-type, non-oscillatory integrals (rule 217); poles contribute residues |
| 6 | **Mellin-Barnes series** (MST) | Gamma-quotient spectra | closing left gives the small-`r` series, right the large-`r` series (rule 55) |
| 7 | **Numeric** (7.13, 7.14) | all above `Pass` | Ogata, FFTLog, QDHT; **ill-posed** when `F` is known only on a finite band or with noise: regularised Fourier-Bessel truncation, error stated, method choice delegated (10.7) |

**Pointwise statement.** For `nu >= -1/2` and piecewise smooth `f` with `integral abs(f) sqrt(r) dr < inf` the inverse returns `(f(r+) + f(r-))/2` at jumps (**midpoint policy**, rule 35); `L2` data give the inverse in `L2(r dr)` only. *Checked*: Yukawa, `a = 1`, `k = 0.75`, `nu = 0`: `H_0{e**(-r)/r} = 1/sqrt(k**2 + a**2) = 0.8` (quadrature 0.8000000000); by involution `H_0{1/sqrt(k**2 + 1)}(r) = e**(-r)/r`.

---

## 7.11 Discrete Hankel transforms: QDHT, Baddour-Chouinard DHT, direct quadrature

**QDHT (rules 28, 207, 208).** With `S = j_(nu,N+1)`, grids `r_m = j_(nu,m) R/S`, `k_m = j_(nu,m)/R` and the symmetric matrix `T_(mn) = 2 J_nu(j_m j_n/S)/(S abs(J_(nu+1)(j_m)) abs(J_(nu+1)(j_n)))`, the transform in **primed coordinates** `f'_n = f(r_n)/abs(J_(nu+1)(j_n))`, `F'_m = F(k_m)/abs(J_(nu+1)(j_m))` is `F' = (R**2/S) T f'` and `f' = (S/R**2) T F'` (derived from the Fourier-Bessel orthogonality, rule 201, using the band-limit `V = S/R` and the duality `R <-> V`; the inverse follows from `T**2 = I`). `T` is symmetric and orthogonal to the accuracy of the band-limit assumption; the **conditions** are (C1) `f` negligible at `r = R` (truncation), (C2) `F` negligible at `k = V = S/R` (band-limit, i.e. `abs(F(V))` below the target), (C3) the **sampling** `r` near `R`: spacing `~ pi R/S`, so `N` is chosen from the bandwidth: `N ~ V R/pi`, (C4) the order `nu > -1`. The Parseval identities in this representation are `integral abs(f)**2 r dr = (2/R**2) sum_m abs(F(k_m))**2/J_(nu+1)(j_m)**2` and `integral abs(F)**2 k dk = (2/V**2) sum_n abs(f(r_n))**2/J_(nu+1)(j_n)**2`. *Checked* (17.6): `nu = 0`, `R = 6`, `N = 48` (`S = j_(0,49) = 153.1534580`), `f = e**(-r**2/2)`: `max abs(T**2 - I) = 4.46e-9`, `max_m abs(F(k_m) - e**(-k_m**2/2)) = 1.06e-9`, and `(2/R**2) sum F(k_m)**2/J_1(j_m)**2 = 0.4999999999999547` against `integral f**2 r dr = 1/2`. **Baddour-Chouinard DHT** (rule 218): `Y_(mn) = (2/j_N) J_nu(j_m j_n/j_N)/J_(nu+1)(j_n)**2`, non-symmetric, inverse by the transpose with weights; selected when the user's convention is that of the paper (the spectral grid on `[0, j_N/R]` without the `S = j_(N+1)` shift). **Direct quadrature** (rule 209): composite Gauss-Legendre, `O(N_k N_r)`, accurate for compactly supported smooth `f`, requires `~ k_max R/pi` panels per oscillation count.

**Method inputs the planner needs (all through hand-offs):** `R` and `V` from the limits engine (decay of `f` and `F`), smoothness (`smooth_f`) from the derivative GST, and the Bessel-zero table `j_(nu,m)`, `J_(nu+1)(j_(nu,m))` (cached by `(nu, N)`; computed by McMahon starts + Newton on `J_nu' = (J_(nu-1) - J_(nu+1))/2`, validated in 17.6: `j_(0,1) = 2.4048255577`, `j_(0,2) = 5.5200781103`, `j_(1,1) = 3.8317059702`).

---

## 7.12 Radial reduction, Abel route, half-integer reductions, angular harmonics

- **n-D radial Fourier** (7.2): rows 129-144 (the 16 `RFP` rows) give the closed forms for `R**2`, `R**3`, `R**n` (Gaussians, exponentials, Yukawa, Coulomb `4*pi/k**2`, ball `4*pi (sin(a k) - a k cos(a k))/k**3`, Riesz kernel `pi**(n/2) 2**(n-alpha) Gamma((n-alpha)/2)/(Gamma(alpha/2) k**(n-alpha))`); the pair lookup returns the H-A / Fourier-A form and the registry converts to the request's Fourier convention (7.2). The **dimension shifting identity** `F_(d+2){f}(k) = -(2 pi/k) d/dk F_d{f}(k)` (rule 45) is a rewrite used to raise `n` by 2 from a known `F_n` (and as a property test: Gaussian `n = 2 -> 4`, 17.7).
- **Half-integer orders** (rows 121-128, 179-184): `H_(1/2){f}(k) = sqrt(2/(pi k)) integral sqrt(r) f sin(k r) dr`, `H_(-1/2){f}(k) = sqrt(2/(pi k)) integral sqrt(r) f cos(k r) dr`, `H_(3/2)`, and `H_(n+1/2){f}(k) = sqrt(2 k/pi) integral r**(3/2) f j_n(k r) dr` (spherical Bessel `j_n`): the HST either evaluates the elementary form directly (kernels `J_(n+1/2)` are elementary, rows 170-174) or **hands the sine / cosine transform of `sqrt(r) f` to the FST** (request kinds `Sine`, `Cosine`, FST 7.13) and multiplies by `sqrt(2/(pi k))`; `F_3{f}(k) = (4 pi/k) integral r f sin(k r) dr` and `F_1{f}(k) = 2 integral f cos(k r) dr` are the same statements in the FST's own convention.
- **Angular harmonics** (rules 41-43): the 2-D decomposition `F_2{f(r) e**(i m theta)} = 2 pi (-i)**m e**(i m phi) H_m{f}`, and Bochner's `R**d` form with orders `l + d/2 - 1`; the Jacobi-Anger expansion is the source of the kernel and a rewrite rule for plane-wave products.
- **Abel route** (rules 46-49; `nu = 0` only): `A f(x) = 2 integral_x^inf f(r) r dr/sqrt(r**2 - x**2)`, `F_1{A f} = F_2{f} = 2 pi H_0{f}`: the Abel-Fourier-Hankel cycle; `H_0 f = (1/(2 pi)) F_1{A f}` (Candel's Abel-FFT algorithm, 7.13); the Abel pairs (rule 48) are table rows (Gaussian `-> sqrt(pi/a) e**(-a x**2)`, disc `-> 2 sqrt(1 - x**2)`, Sonine-type `-> sqrt(pi) Gamma(mu+1)/Gamma(mu+3/2) (1 - x**2)**(mu+1/2)`); the inverse Abel `f(r) = -(1/pi) integral_r^inf (A f)'(x) dx/sqrt(x**2 - r**2)` is an ill-posed numerical step (regularised differentiation, 7.10.2 route 7). Tomography and plasma-diagnostic rows (rules 290-291) are recognised as this composition.

---

## 7.13 Log-grid and oscillatory-quadrature algorithms

**FFTLog / Siegman / Talman (rules 210-213).** The substitution `r = r_0 e**(alpha x)`, `k = k_0 e**(alpha y)` turns `F(k) k = integral g(x) J_nu(r_0 k_0 e**(alpha(x+y))) e**(alpha(x+y)) dx` into a **correlation** (Siegman, FFT, `O(N log N)`); Talman uses the exact Mellin kernel of 7.9; **Hamilton's FFTLog** transforms the biased function `a(r) r**q` with the kernel `u(t) = 2**(q+it) Gamma((nu+1+q+it)/2)/Gamma((nu+1-q-it)/2)` (`= M[J_nu](1 + q + i t)`, 7.9). The **Hamilton conditions** the planner enforces (`HstDhtPlan`): (H1) **bias window** `-nu - 1 < q < 1/2` (convergence of the Mellin kernel; the choice `q = 0` is unitary: `abs(u) = 1`); (H2) **decay**: the biased `f` must decay at both ends of the grid or be zero-padded (the log-grid is periodic: wrap-around aliasing otherwise); (H3) **low ringing**: choose the offset `k_0 r_0` so that the Nyquist coefficient `u(t_(N/2)) (k_0 r_0)**(-i t_(N/2))` is real, i.e. `ln(k_0 r_0) = (arg u(t_(N/2)) - n pi)/t_(N/2)` with `t_(N/2) = pi/h` and `n` the integer closest to the requested offset (**derived here from the real-Nyquist requirement; the closed-form phase and the choice of `n` are a design statement, only `abs(u) = 1` at `q = 0` was run**); (H4) even `N`, uniform `h = ln(r_max/r_min)/(N-1)`, `f` and `F` both resolved on the grid (`h` small enough that the log-band-limit of `g` is respected: aliasing bound from the Mellin decay of `M[f]`). The result states the truncation and aliasing bounds; it is never typed `Symbolic`. The line integral of 7.9 (trapezoid in `t`) is the continuous counterpart and the independent verification of an FFTLog result.

**Ogata (rule 214).** `integral_0^inf g(x) J_nu(x) dx ~ pi sum_(k=1..N) w_k g(pi psi(h xi_k)/h) J_nu(pi psi(h xi_k)/h) psi'(h xi_k)` with `psi(t) = t tanh((pi/2) sinh t)`, `xi_k = j_(nu,k)/pi` and `w_k = Y_nu(pi xi_k)/J_(nu+1)(pi xi_k)`; at a zero of `J_nu` the Wronskian `J_(nu+1) Y_nu - J_nu Y_(nu+1) = 2/(pi x)` gives **`w_k = 2/(pi j_(nu,k) J_(nu+1)(j_(nu,k))**2`**, so no `Y_nu` evaluation is needed (used in the check below). For a Hankel integral `H_nu{f}(k) = k**(-2) integral x f(x/k) J_nu(x) dx` the integrand is `g(x) = x f(x/k)/k**2`. *Checked* (17.6): `nu = 0`, `f = r e**(-r)`, `k = 2` (catalog row 145: `(2 - k**2)/(k**2 + 1)**(5/2) = -0.0357770876`): `N = 80`, `h = 0.2`: `0.00637` (wrong: `h` too large for the singularity of `f` at `r = -1`), `h = 0.1`: `-0.03516391` (1.7 % error), `h = 0.05`: **`-0.03577710`** (error `1.5e-8`); the halving rule "`h <- h/2` until two successive values agree to `tol`" is therefore the planner's strategy and the cost is `N` Bessel evaluations per `k`. Cost per target frequency: `N (c_J + c_f + 20)`.

**Longman (rule 215)**: split at consecutive zeros of `J_nu(k r)` into an alternating series of partial integrals and accelerate (Euler, Shanks / epsilon-algorithm); for slowly decaying monotone `f` (conditional convergence). **Levin and Filon-type (rule 216)**: use Hankel's asymptotic expansion of `J_nu` (rule 328; the `P`, `Q` series with `a_k(nu) = prod (4 nu**2 - (2j-1)**2)/(k! 8**k)`) in a collocation / Filon rule whose error is **independent of `k`**; for chirped or rapidly oscillating profiles (Fresnel kernels, rule 264). **Contour rotation (rule 217)**: `J_nu = (H_nu^(1) + H_nu^(2))/2`, rotate to `K_nu`-type integrals when `f` is analytic in the quadrant. **Abel-FFT (rule 49)**, `nu = 0`: the Abel step by one integral per `x` (`O(N**2)` direct, `O(N log N)` with Chebyshev / FMM) then a 1-D FFT. **Johnson / Sidi (rule 219)**: asymptotic expansion + exponential substitution reduces to Fourier-type integrals; **fast multipole / Chebyshev (rule 220)** for `O(N log N)` Fourier-Bessel and Hankel series on non-uniform nodes.

**Index transforms (route `IDX`, rules 221-233).** The **Hankel-Clifford** transform `F(y) = integral f(x) (x y)**(-nu/2) J_nu(2 sqrt(x y)) dx` equals `2**(nu+1) k**(-nu) H_nu{s**(-nu) f(s**2)}(k)` with `x = s**2`, `y = k**2/4` (derived; pair `x**nu e**(-x) -> e**(-y)`, a weighted-Gaussian row at `a = 1`): the HST **reduces it to a Hankel request** and plans it. Kontorovich-Lebedev, Mehler-Fock, Weber and Meijer transforms have **other kernels** (`K_(i tau)`, `P_(-1/2 + i tau)`, `J Y` combinations, `K_nu(s x)`): only the stated pairs (KL: `e**(-x) -> pi tau/sinh(pi tau)`) are table leaves; any other request is planned by `Integral` (IST) / `Numeric` when a kernel evaluator is bound, else `E16101`. Modified Hankel kernels `I_nu`, `K_nu` (rule 231) belong to exponentially growing or decaying profiles and are not Hankel transforms of the same family (7.6).

---

## 7.14 Numeric fallback ladder with error control

Order (the same philosophy as the FST 7.14 and MST 7.12, cost model 9.2): (1) `Series` or table at a **point** if the profile is in a table family; (2) **method selection** by the functional-approximation tree (10.7) among `Ogata`, `FftLog`, `Qdht`/`Dht`, `Longman`, `Levin`/`Filon`, `ContourRot`, `AbelFft`, `GaussLegendre` from the facts: number of target frequencies, grid type (log / Bessel-zero / uniform / none), smoothness, decay (`beta_rinf`), oscillation index `k R`, analyticity strip, `nu`; (3) the result carries `err_bound` and `err_is_rigorous` (rigorous only when a certified bound exists: Parseval defect on a finite series, a Gauss-Kronrod pair, the aliasing sum of a log-grid); (4) **independent verification** by a second method of a different family (default pair: `Ogata` against `Longman`, `FftLog` against the Mellin line integral of 7.9, `Qdht` against direct Gauss-Legendre) at `n_points` deterministic sample frequencies; disagreement beyond `tol_stamp` discards both and tries the next method; exhaustion is `E16103`. The budgets `ogata_nodes`, `zeros_max`, `grid_n_max`, `quad_panels` of `HstConfig` (14) are the Hankel-specific additions to the TEC budgets (9.4).

---

# 8. COMPOSITION, ORDERS, WINDOWS & VERIFICATION

## 8.1 Result composition over the tree

Each rule of 7.3 composes the results of its operands with an **algebra over order, window, exponents and strip** (the Hankel analogue of the MST's strip algebra; no operator here shifts a strip, which is why the TEC's `min(strip_sigma)` suffices for the centred `k`-strip):

| Combinator | Order | `(alpha_r0, beta_rinf)` | window `(mu_lo, mu_hi)` | `strip_sigma` (k) |
| :--- | :--- | :--- | :--- | :--- |
| sum, `a*f + b*g` | must be equal | `min`, `min` | intersection | `min` |
| scale `f(alpha r)` | same | same | same | `alpha * sigma` |
| `r**p f` | same | `(alpha + p, beta - p)` | `(mu_lo + p, mu_hi + p)` | `sigma` |
| `r f` raise / lower | `nu + 1` / `nu - 1` | `(alpha + 1, beta - 1)` | shifted by 1 | `sigma` |
| `f/r` | `nu -+ 1` pair | `(alpha - 1, beta + 1)` | shifted by -1 | `sigma` |
| `Delta_nu f` | same | `(alpha - 2, beta + 2)` | shifted by -2 | `sigma` |
| Bessel factor `J_mu(b r) f` | same | `(alpha + mu, beta + 1/2)` | — | `sigma` (Bessel-Gauss: `+inf`) |
| product `f g` (`nu = 0`) | `0` | `(alpha_f + alpha_g, min(beta_f + beta_g, ...))` | — | `sigma_f + sigma_g` (decay rates add) |
| involution `H_nu f` | same | `(alpha, beta)` of the **spectrum** from `decay_k` and `F_nu` smoothness | swapped by the Mellin map `mu -> 1 - mu` (7.9) | `sigma_F` from the profile of `F` |

## 8.2 Regions, orders, analyticity

The region of a result is the set of `k > 0` where the closed form is valid (gaps at the singular set), the **order** and its validity, the r-side exponents and conv kind, the window (for power laws), the strip and support hull. Evaluation outside the region without a continuation is `E16105`; an evaluation at an excluded point returns the regular part and the singular set in the error detail.

## 8.3 Convention policy

Conventions are **never implicit**. The default is H-A (symmetric, `cb = 1`, `ca = 0`) unless a request supplies another (7.2); conversion happens at the *boundary* of each rung (table instantiation, hand-off reply) and never silently inside an expression. A plan whose operands use different weights, or an order that is not the request's, fails with `E16104` / `E16102`. The radial-Fourier hand-offs always state the FST convention and the dimension `n` on the wire.

## 8.4 `[TEC]` Verification stamps (soundness contract, Hankel instantiation)

**Contract:** a result leaves Stage E only with a stamp other than `Unverified` (TEC 8.4). The Hankel meanings:

| Stamp | How it is earned | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with all guards (including the **order guard**) satisfied, constants bound, convention converted by 7.2 | catalog trust (the catalog is checked back by the build-time test 18.4) |
| `RoundTrip` | the **involution through a different route** (7.10.2): the closed form is transformed back by a route other than the reverse-index entry used to derive it (the forward engine on the result, partial fractions + Sonine rows, Mellin-Barnes) and compared with the profile after canonicalisation (midpoint at jumps); when symbolic equality is inconclusive, `n_points` sample radii against a numeric inverse (Ogata / FFTLog) | proof of invertibility on the region |
| `Parseval` | for `L2(r dr)` results: `integral abs(F)**2 k dk = (2 pi)**(2 ca) integral abs(f)**2 r dr` (both sides closed form through the IST, or numeric); for series: the weighted sum of 7.8; for the QDHT the two sums of 7.11 | energy consistency, catches wrong scale factors (a missing `2 pi`) |
| `Pairing` | `<H f, phi> = <f, H phi>` with Laguerre-Gauss eigenfunctions plus one non-eigen test function (7.6) | the stamp for `Distribution` / `Measure` results |
| `Quadrature` | the defining integral at `n_points` frequencies by an independent quadrature (Ogata, Longman, Gauss-Kronrod) at the same tolerance | value correct to `err_bound` |
| `Symmetry` | order-aware necessary conditions: `k**(-nu) F_nu` even in `k`; `F_nu(0)` from the zeroth moment (`nu = 0`) or `0` (`nu > 0`); reality for real `f`; eigen test (`F = +-f`); support-hull and analyticity consistency; the leading small-`k` power `k**nu` | cheap necessary condition; **never sufficient alone** |
| `ProvenNone` | `E16102` case with the cited reason (no diagonal convolution, exponential growth, order mismatch) | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

**Forward / inverse consistency checks** (one tree, one engine): (1) `H H f = f` (a.e.; midpoint at jumps; `H_nu**2 = I`, spectrum `{+1, -1}`, rule 36); (2) **idempotent conversion** `H-A -> H-C -> H-A` returns the original text and weights; (3) Plancherel with the constant `(2 pi)**(2 ca)`; (4) **eigenfunction** property of Laguerre-Gauss functions (eigenvalue `(-1)**n`); (5) **radial equivalence**: `F_n` obtained through the Hankel route equals the FST's result for `n = 1` (cosine), `n = 2`, `n = 3` (sine) in every FST convention, and the dimension shift `F_(n+2) = -(2 pi/k) dF_n/dk`; (6) **Mellin consistency**: `M[F_nu](s) = M[J_nu](s) M[f](2 - s)` at a sample `s` in the common strip (7.9); (7) **mirror integrity** of the reverse index: two rows with the same transform text and order give equal results; (8) **reverse-key uniqueness** of 6.9.

A **stamp failure** discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16103` (never in a wrong answer).

## 8.5 Branch-, sign- and normalisation-sensitive identities

`k**nu` for non-integer `nu` takes the real positive branch on `k > 0` (the region excludes `k <= 0`); `J_nu(-z) = e**(i pi nu) J_nu(z)` is why `cb <= 0` is rejected; `J_(-n) = (-1)**n J_n` folds negative integer orders (not valid for non-integer negative orders); `sqrt(a**2 - k**2)` / `sqrt(k**2 - a**2)` in rows 22-23 and the Sommerfeld identity (rule 26) are **piecewise by region** (`H(a - k)`, `H(k - a)`; the Sommerfeld root `sqrt(k**2 - kappa**2) = -i sqrt(kappa**2 - k**2)` for `k < kappa` selects the decaying branch): the guard picks the row, nothing is analytically continued silently; **jump values** (`H(0)`, the disc edge `r = a`, the Weber discontinuous integrals at `r = a`: `pi/2`, `1/(2a)`) are almost-everywhere conventions with the Dirichlet midpoint; `Hankel functions` `H_nu^(1,2)` are **not** the transform: the disambiguation guard of 6.7 prevents the mix-up; `sinc` / `jinc` normalisations (`2 J_1(x)/x` versus `J_1(x)/x`) are distinct heads canonicalised in Stage A.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Bessel-operator chain fusion**: `Delta_nu**m` and any polynomial `P(Delta_nu)` applied to a profile is one multiplier `P(-(c k)**2)` in Hankel space; `ihankel(m(k) * hankel(f))` is one **spectral operator** with the symbol hoisted out of time loops (heat, wave, plate, Helmholtz steppers, 10.9).
- **Transform cancellation**: `ihankel(hankel(x))` over several functions is cancelled when summaries show matching order and convention (self-reciprocity makes `H H = I` the commonest cancellation).
- **Cache by order**: closed forms of a profile are cached by `(order, convention)`; zero tables and QDHT matrices by `(nu, N)`; FFTLog kernels `u(t)` by `(nu, q, N, h)`.
- **Weight bookkeeping** for rotation-invariant layers (rule 285): the radial filter `h(r)` acts as multiplication by `2 pi H_0{h}` in Fourier space; the plan parametrises `H_0{h}` directly and keeps the weights `r dr` in the adjoint (10.1).

## 9.2 Cost model and method dispatch

Model units (TEC 9.4): table probe 1, rung 8, real flop `1/64`. Constants (**targets**): `c_J = 60` flops per `J_nu` evaluation (series / asymptotic), `c_G = 200` per complex Gamma, `c_f` = flops of the profile.

| Method | Cost per transform (flops) | One-time cost | Applies when |
| :--- | :--- | :--- | :--- |
| Table / closed form | `c_closed` (a few tens) | probe | row hit |
| Ogata | `N_O (c_J + c_f + 20)`, `N_O ~ 80` (halving doubles it) per `k` | zero table `N_O c_J` | analytic `f`, few `k` |
| Longman | `Z * 15 (c_J + c_f)`, `Z ~ 20-60` per `k` | — | monotone slowly decaying `f` |
| QDHT | `2 N**2` for all `N` frequencies | `N**2 c_J` (matrix, cached) | bandlimited `f`, full spectrum on the Bessel grid |
| Direct Gauss-Legendre | `N_k N_r (c_J + c_f + 4)` | — | compact support, small `N_k` |
| FFTLog | `5 N log2 N + N` | `N c_G` (kernel, cached) | many `k` on a log grid, near-power-law `f` |
| Abel-FFT | `N**2` (or `N log N`) `+ 5 N log2 N` | — | `nu = 0`, uniform radial data |

Dispatch rule: pick the minimum cost among the methods whose **conditions** hold (7.11, 7.13). For `N_k` frequencies the QDHT beats per-`k` Ogata when `2 N**2 < N_k N_O (c_J + c_f + 20)`: for `N = N_k = 48`, `c_f = 30`: `4608` against `48 * 80 * 110 = 422400`, a ratio of about `92` (target numbers); for a single frequency Ogata wins. The decision is deterministic and recorded in the trail.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consing of profiles shares the radial sub-expressions across requests (a Gaussian used at orders 0 and 1 shares the node); canonical forms: `a*r` with `a > 0` first, `r**p * r**q` merged, `exp(-a*r**2)` with the coefficient collected, `(a**2 - r**2)**mu H(a - r)` with `a` positive, `besselj(nu, c*r)` with the order literal normalised (`-n -> n`, sign folded for integers). The rewrite system of 7.3 never expands a product of sums unless the expansion creates a table hit.

## 9.4 `[TEC]` Transform cost units and budgets shared with the sibling engines

The units and budget names (`ladder_budget`, `peel_budget`, `n_points`, `tol_stamp`, `duality_depth`, `handoff_deadline`, convention default policy) are those of TEC 9.4; the Hankel engine adds `bessel_order_range` (accepted `Re nu` interval, default `(-1, 64)`), `ogata_nodes`, `zeros_max` (largest zero table), `grid_n_max`, `quad_panels` and `order_shift_budget` (default 4).

---

# 10. CROSS-ENGINE HAND-OFFS

## 10.0 `[TEC]` The hand-off protocol

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow the protocol of TEC 10.0 (`TecHandoff`: `request_id` = content hash of the typed payload, `engine` = `TecPeer`, `deadline_tc`, `peer_tree_sha_lo`, `mandatory`) unchanged; a reply that arrives after its deadline is ignored for this plan but kept in the memo cache; a peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals. **One gap in the core's peer enumeration** (reported in 18.6): `TecPeer` of TEC 10.0 lists `0 Deriv ... 14 Sequences` but **no value for the Fourier engine**, which the Laplace, Z, Mellin and Hankel engines all need as a peer; the Hankel engine uses the **wire kinds** 1 / 2 of the IST's `TransformRequest` for Fourier (which exist) and proposes `TecPeer 15 = Fourier` for the `TecHandoff.engine` field.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) |
| 3 | Series engine | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) |
| 4 | Integral engine | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) |
| 5 | Residue engine | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../../math/functional-approx/functional-approx.md) |
| 10-13, 15 | Sibling transforms | [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](./hankel-shadow-tree-engine.md) (this document), [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) (15, proposed) |
| 14 | Sequences engine | [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), catalog [`sequences.md`](../../math/sequences/sequences.md) |

## 10.1 Derivative GST: property proofs, parameter derivatives, and the exact weighted adjoint rules

**Direction 1 (HST asks).** (a) `Delta_nu g`, `g'`, `g''` of a concrete profile for the Bessel-operator rule and its boundary-term check (7.3); (b) `d/dk` of a *result expression* for the `k`-differentiation rules (`H_(nu+1){r f} = -k**nu d/dk (k**(-nu) F_nu)`, rule 51; dimension shift `-(2 pi/k) d/dk F_d`, rule 45); (c) **parameter derivatives** of a closed-form transform. The wire types are the IST's `DerivRequest`/`DerivReply`. The Leibniz certificate is the FST's (`FstLeibnizPlan` renamed `HstLeibnizPlan`, same fields: `inner_request`, `conditions_ok`, `certificate` 0 closed form differentiated directly, 1 dominated convergence, 2 `L2` / distributional, 3 none). *Checked* (17.1): `F(k; a) = (1/(2a)) e**(-k**2/(4a))`, `dF/da = F (-1/a + k**2/(4 a**2))`; at `a = 2`, `k = 1.5` this is `-0.0678176205` and the central difference of the defining integral gives `-0.0678176205` (difference `8e-12`). The class summary exports `depends_on_param`; the **order is not differentiable** (a discrete index), so parameter derivatives are taken only in continuous parameters.

**Direction 2 (the GST asks): the exact adjoint rules.** A Hankel transform is **linear**, so the gradient of a transform output is the transform of the cotangent with the exact constants and **weights**. **Convention of cotangents** (stated once, as in FST 10.1): for a real loss `L` and complex output `X`, `X_bar = dL/dRe X + i dL/dIm X`; real inputs take `Re(A^H X_bar)`; **inner products carry the weights**: `<a, b> = Re integral conj(a) b r dr` on the profile side and `Re integral conj(A) B k dk` on the spectrum side (symmetric weight; `dr`, `dk` for the asymmetric convention; `omega_n r**(n-1) dr` when a radial `R**n` function is paired in Lebesgue measure: the constant `omega_n = 2 pi**(n/2)/Gamma(n/2)` is the same on both sides and cancels in the adjoint).

| # | Operator | Adjoint (exact) | Verified |
| :-: | :--- | :--- | :--- |
| 1 | continuous `T_(ca,cb)`, kernel `A_f J_nu(c k r)`, weights `r dr -> k dk` | `T^* g(r) = A_f integral g(k) J_nu(c k r) k dk = (A_f**2/c**2) T^(-1) g = (2 pi)**(2 ca) T^(-1) g`: **unitary (`ca = 0`: H-A, H-C) self-adjoint; H-D (`ca = 1`): `T^* = (2 pi)**2 T^(-1) = 2 pi H_0`** (the **weights are essential**: with Lebesgue `dr` the same operator is not self-adjoint even when unitary) | 2-D angular convention: `f = e**(-r**2/2)`, `g = e**(-k**2)`: `<T f, g> = 2 pi/3 = 2.0943951024`, `<f, T^* g> = 2.0943951150` (quadrature, difference `1.3e-8`) |
| 2 | asymmetric `T~` (kernel `sqrt(k r)`, measure `dr`) | `T~^* = T~^(-1) = T~` (self-adjoint involution on `L2(dr)`, rule 38) | follows from 1 with `g = sqrt(r) f` |
| 3 | spectral multiplier `y = H^(-1)(m(k) H x)` (Bessel-operator functions `P(Delta_nu)`, heat `e**(-alpha k**2 t)`, wave `cos(c k t)`, fractional Laplacian `k**(2 s)`, propagation phase `e**(i z sqrt(kappa**2 - k**2))`) | `x_bar = H^(-1)(conj(m) H y_bar)` (**conjugate multiplier**; real symbols are self-adjoint); `m_bar(k) = Re(conj(X(k)) Y_bar(k)) * k` per frequency (weight `k dk`, `X = H x`, `Y_bar = H y_bar`) | follows from 1 (unitary conventions) |
| 4 | Fourier-Bessel synthesis `S: c -> f = sum c_m J_nu(j_m r/R)` (Dirichlet) | in `l2_w`, `w_m = (R**2/2) J_(nu+1)(j_m)**2`, `S` is an isometry onto `L2(r dr)`: `S^* = S^(-1) = A` (analysis); in the **raw** `l2`: `(S^* g)_m = integral conj(g) J_nu(j_m r/R) r dr`, the **unnormalised finite Hankel transform** (no `2/(R**2 J**2)` factor) | Parseval of 7.8; finite-Hankel of the Bessel operator carries the boundary term (rule 206) |
| 5 | QDHT in primed coordinates `F' = (R**2/S) T f'` | `T` symmetric, exactly orthogonal only for nu = +-1/2 (approximately orthogonal otherwise, measured max abs of T**2 - I about 1e-7 at nu = 0, N = 16): `(R**2/S T)^T = R**2/S T` (self-adjoint up to the scalar); **raw samples** `H_raw = D_k (R**2/S) T D_r**(-1)`, `D = diag abs(J_(nu+1)(j))`: `H_raw^T = (R**2/S)**2 D_r**(-2) H_raw^(-1) D_k**2` | exact identity (symmetry of `T`), checked `1.1e-16` (`N = 8`, `R = 3`); `T**2 = I` to `4.5e-9` (`N = 48`) |
| 6 | Baddour-Chouinard `Y`, Ogata / direct quadrature matrices `K_(jm) = w_m r_m J_nu(k_j r_m)` | transpose (real kernel); the quadrature weights `w_m` move to the other side; the adjoint plan **reuses the same Bessel table** | follows from 5 |
| 7 | FFTLog (kernel `u(t) = M[J_nu](1 + q + i t)` on a geometric grid) | `q = 0`: `abs(u) = 1` so the log-grid transform is unitary up to the grid weights, adjoint = conjugate kernel `u(-t)`; `q != 0`: **not unitary**, the bias weights `r**q`, `k**(-q)` move to the other grid (**design statement, not run**) | `abs(u(3 i)) = 1` checked |
| 8 | order-shift operators `D_nu^+ = r**(-nu-1) d/dr r**(nu+1)`, `D_nu^- = r**(nu-1) d/dr r**(1-nu)` | `(D_nu^+)^* = -D_(nu+1)^-` in `L2(r dr)` (boundary terms vanish); on the spectrum side `H D_nu^+ = k H_(nu+1)`: the adjoint of the multiplication by `k` is itself | `<D_0^+ f, g> = -<f, g'>`: `f = e**(-r**2/2)`, `g = r e**(-r**2)`: `0.1111111111 = 1/9` both sides |
| 9 | radial `R**n` reduction (7.12) | the radial reduction of the FST adjoint: `(2 pi)**(n ca) T^(-1)` with the `n`-D convention constants, the pre-weight `r**(n/2-1)` on the profile and the post-weight `k**(1-n/2)`; weights as in the header | follows from 1 and FST 10.1 rule 1 |
| 10 | Hankel spectral layers (rotation-invariant conv, Hankel neural-operator layer, rules 285-287) | rule 3 on the QDHT nodes (rule 5); the learned symbol `W(k_m)` has gradient `Re(conj(X') Y_bar')` in primed coordinates | follows from 3, 5 |
| 11 | magnitude loss `L(abs(X)**2)` | `X_bar = 2 dL/d(abs(X)**2) X`, then rule 1 | — |
| 12 | `r**2` multiplication, `Delta_nu` | self-adjoint operators on their domains (symmetric: boundary terms vanish, 7.3); `Delta_nu` is the Hankel multiplier `-k**2` | rules 3, 8 |

The adjoint plan is emitted as an `HK_ADJOINT` op (12.5) pointing at the **same Bessel table / QDHT matrix with the conjugate or transposed constants** above, so a Hankel spectral layer costs one matrix product forward and one backward with no extra kernel code.

## 10.2 Integral engine: defining integrals, Parseval integrals, Bessel-type integrals

The IST is asked for: the **defining integral** `integral f J_nu(k r) r dr` on a table miss (Weber-Schafheitlin, Sonine, Lipschitz-Hankel, closure, rules 72-77, the 16 value rows 152-167); **Parseval integrals** `integral abs(f)**2 r dr`, `integral abs(F)**2 k dk` (rows 185-186: disc `a**2/2 = a**2 integral_0^inf J_1(x)**2 dx/x` with `integral J_1**2/x = 1/2`, checked: `0.49992` to `x = 4000` plus the tail `1/(pi * 4000) = 8e-5`); the **moment integrals** of 7.10.1; definite integrals of Bessel products for norms. The HST answers the IST's `TransformRequest` **kind 5** (Hankel) and, being its own inverse, accepts inverse requests with the same kind and the `dir` field. Cycle guard: `request_id` chains of depth 2.

## 10.3 Residue engine (contour-rotation inversion, Sommerfeld branch cuts)

For meromorphic spectra the inverse integral is rotated (7.10.2 route 5): the HST sends the residue engine the integrand `F(k) k H_nu^(1)(k r)` (the *Hankel function* kernel, route `DIS`: this is where a Hankel function legitimately appears) on the upper half plane, with `want = 1` (individual `(location, order, residue_expr)` so that the `r`-dependence stays symbolic; one call serves every `r` regime) and, for the Sommerfeld-type spectra with `sqrt(k**2 - kappa**2)`, the **branch-cut** option of the residue request (contour code `indented` along the cut, **PENDING CONVENTION**, same codes as FST 10.3). The residues of `1/(k**2 + a**2)**(mu+1)` at `k = i a` give the `K_(nu-mu)(a r)` family; the Hankel-function representation of the outgoing wave (rule 309: `(i/4) H_0^(1)(kappa abs(x - x'))` is the 2-D Green's function of `Delta + kappa**2`) is returned as a closed form.

## 10.4 Partial-fractions engine

Rational spectra in `u = k**2` (`k**nu P(u)/Q(u)`): the HST asks for the decomposition into `c_j/(u + a_j**2)**m` (and the polynomial part, which maps to distributions at `r = 0`, i.e. a **non-transformable** part: `E16102` note), then applies the Sonine / Matern rows termwise (7.10.2 route 4). Exchange type: the partial-fractions request/reply of the PF engine with the variable `u`.

## 10.5 Limits engine (regularity, growth, endpoint values)

The limits engine supplies `alpha_r0` and `beta_rinf` (the exponents of `f` at `0+` and `+inf`, including `log` factors), the order of the **edge singularity** `(a - r)**mu` (7.7), `F_nu(0)` for `nu = 0`, the small-`r` expansion coefficients `c_n` (also through the series engine), the **boundary-term limits** `r (g' J_nu - k g J_nu')` at `0` and `inf` for the Bessel-operator rule, and the large-`k` behaviour of `F_nu` for the converse direction. A peer that cannot decide downgrades the space to `Unknown` and, in `strict` mode, raises `E16105`.

## 10.6 Mellin engine: the log change of variable and the Mellin-multiplier form

The Hankel transform is `M[F_nu](s) = M[J_nu](s) M[f](2 - s)` (rule 54, 7.9). The interface (both directions, wire kinds 4 / 5 of `TransformRequest`):

| Direction | Request | Reply | Strip / window mapping |
| :--- | :--- | :--- | :--- |
| **HST -> MST** | `MstReqKind::Cont1D` of `f` (symbol `M[f](s)`, strip `(alpha, beta)`, pole table) | `TecResult` + `MelRegionExt` | the HST forms `M[F_nu](s)` on the strip `(-nu, 3/2) intersect (2 - beta, 2 - alpha)` (the reflection `s -> 2 - s` is `MstStripAlgebra.reflect_pair` with `c0 = 2`) |
| **HST -> MST** | `MstUnifier.unify` of the Gamma-quotient symbol (7.5.1) | Fox-H / Meijer-G normal form | cancellation of Gamma factors decides `1F1` vs `exp`, `2F1` vs algebraic |
| **HST -> MST** | `MstReqKind::Asymptotic` of `F_nu` (7.10.1) | expansion terms with exponents and the remainder exponent | the poles of `M[J_nu]` give `k**(nu+2j)`, the poles of `M[f](2 - s)` the large-`k` terms |
| **MST -> HST** | radial `R**n` Fourier request of order `n/2 - 1` | `TecResult` in the request's convention + the symbol `M[F](s)` with the strip above | the **pole table of the symbol** is part of the reply |
| **Window <-> strip** | the Hankel power window `(-nu - 1, 1/2)` in `mu` is the Mellin strip `(-nu, 3/2)` of `J_nu` shifted by one (`s = mu + 1`) | — | consistency check of 8.4 (6) |

The logarithmic change of variable `r = e**x` turns the radial transform into a **correlation** with the kernel `J_nu(e**(x+y))` (FFTLog, 7.13); the grid methods are planned by the HST and the Mellin line integral is its independent verifier. *Checked* (17.6): the Mellin-multiplier identity at `nu = 1/2`, `s = 0.7` and the Barnes line integral of 7.9.

## 10.7 Functional-approximation tree (method choice, error control, regularised inversion)

The HST delegates the **method choice** for numerical transforms (rungs 16-18) through one typed request:

```vetra
$struct: HankApproxRequest {
    u8   kind;                 # 0 pointwise oscillatory integral, 1 log-grid transform, 2 discrete matrix transform, 3 series truncation, 4 regularised inverse
    f64  nu_re; u8 nu_kind;    # order
    u32  n_freq;               # number of target frequencies (1 = a single value)
    u8   grid;                 # 0 none, 1 geometric, 2 Bessel zeros, 3 uniform
    f64  r_scale; f64 beta_rinf; f64 alpha_r0;       # decay and small-r exponents (limits hand-off)
    f64  osc_index;            # k_max * R / pi  (number of oscillations on the support)
    f64  strip_sigma;          # analyticity strip of the profile in r (Ogata step choice)
    f64  smoothness;           # smooth_f
    f64  tol; u8 wish;         # HstWish
    u64  seed;                 # deterministic
}
$struct: HankApproxReply {
    u8   algo;                 # HstAlgo chosen (Ogata, Longman, Levin, Filon, FftLog, Qdht, Dht, AbelFft, GaussLegendre, ContourRot, FourierBessel)
    u32  n; f64 h; f64 r_max; f64 q; f64 kr;         # nodes / log step / extent / FFTLog bias and offset
    f64  err_bound; u8 err_is_rigorous;              # truncation, band-limit, aliasing, quadrature
    u64  cost_estimate;
}
```

The tree owns the cost / accuracy models (Gauss-Kronrod pairs, Euler / Shanks acceleration, Chebyshev / fast-multipole variants, Tikhonov and truncated Fourier-Bessel regularisation for the ill-posed inverse Abel and band-limited inverse transforms); the HST owns the Bessel-specific constraints (7.11, 7.13) and **checks the reply against them** (for example an `FftLog` reply with a bias outside `(-nu - 1, 1/2)` is rejected). Rigorous bounds exist only for finite series and Gauss-Kronrod pairs; every other bound is typed `err_is_rigorous = 0`.

## 10.8 Sibling transform engines (Fourier, Laplace, Z, Mellin)

| Sibling | Relation | Direction |
| :--- | :--- | :--- |
| **Fourier** ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md)) | **radial reduction** (7.2, FST 7.12): the n-D Fourier transform of `g(abs(x))` in any FST convention is the Hankel transform of order `n/2 - 1` with weight `r**(n/2-1)` and exact scale `ka**n (2 pi)**(n/2) (c k)**(1 - n/2)`; **half-integer orders**: `H_(+-1/2)` is the sine / cosine transform of `sqrt(r) f`; **Abel route** `H_0 = (1/(2 pi)) F_1 o A`; the **angular harmonics** of a 2-D transform are Hankel transforms of the angular index | FST -> HST: `RadialND` request `{n, g, FST convention (ca_F, cb_F)}`, reply `TecResult` in that convention (the registry executes the conversion); HST -> FST: `Sine` / `Cosine` request kinds for `sqrt(r) f`, `F_1` of an Abel projection; wire kinds 1 / 2; cycle guard depth 2 |
| **Laplace / inverse Laplace** ([`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md)) | the Lipschitz-Hankel integrals (rule 75) are Laplace transforms **in `k`** of `J_nu(k r) k**p`: `integral_0^inf e**(-k z) J_0(k r) dk = 1/sqrt(r**2 + z**2)`; the exponential-growth and heat-kernel cases of 7.6 and 10.9 | HST asks Laplace for causal-exponential kernels in the `z` or `t` variable of a PDE reduction; Laplace never asks the HST |
| **Z / inverse Z** ([`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md)) | **no relation**: the discrete Hankel transforms are Bessel-zero matrix transforms, not Z transforms; sequence-valued Fourier-Bessel coefficients are `l2_w` sequences handed to the sequences / series engines only for closed-form tails | none |
| **Mellin** ([`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md)) | 10.6 | both ways |

Wire types are the IST's `TransformRequest`/`TransformReply` (kinds 0 Laplace, 1 Fourier, 2 InvFourier, 3 InvLaplace, 4 Mellin, 5 Hankel, 6 Z, 7 InvZ). The HST answers kind 5; it is the caller for kinds 0-4 and never calls 6, 7.

## 10.9 PDE registry hand-off notes (axisymmetric, cylindrical and spherical problems)

The PDE catalog ([`pde.md`](../../calculus/differential-equations/pde/pde.md), container [`pde-tree-container.md`](../../calculus/differential-equations/pde/pde-tree-container.md)) and the ODE catalog ([`ode.md`](../../calculus/differential-equations/ode/ode.md)) are the peers of a `PdeAxi` request. The **division of labour** (every PDE below has a Hankel-space ODE):

| Problem (HST rule / row) | Hankel-space ODE (`H_n` in `r`, order `n` = angular index) | Solution handed back | Inversion |
| :--- | :--- | :--- | :--- |
| Laplace half-space `z > 0`, `u(r,0) = g` (rule 245, row 29, 292-294) | `U_zz - k**2 U = 0` (rule 25) | bounded `U = G_0 e**(-k z)`; layer `0 < z < h`, `u(r,h) = 0`: `G_0 sinh(k(h - z))/sinh(k h)` (rule 246) | `u = integral G_0 e**(-k z) J_0(k r) k dk`; unit data: `z/(r**2 + z**2)**(3/2)` (rule 247, checked `0.4722620104` both, `z = 0.7`, `r = 0.9`) |
| Poisson `Delta u = -rho` (rule 248) | `U_zz - k**2 U = -R(k, z)` | Green's function `e**(-k abs(z - z'))/(2 k)` | by 7.10.2 |
| Helmholtz (rules 249, 262-263) | `U_zz + (kappa**2 - k**2) U = 0` | radiation branch `e**(i sqrt(kappa**2 - k**2) z)`, `Im >= 0` (propagating `k < kappa`, evanescent `k > kappa`) | Sommerfeld / Weyl identities; residue engine for the branch cut (10.3) |
| Heat `u_t = alpha (u_rr + u_r/r)` (rules 250-252, rows 30, 295-296) | `U_t = -alpha k**2 U` | `U_0 e**(-alpha k**2 t)` | Gaussian datum: `u = e**(-a r**2/(1 + 4 a alpha t))/(1 + 4 a alpha t)` (checked `0.3542378620` both, `a = 1`, `alpha = 1/2`, `t = 0.4`, `r = 0.9`); disc: Fourier-Bessel series `sum c_m J_0(j_m r/R) e**(-alpha (j_m/R)**2 t)` (finite Hankel, 7.8) |
| Wave (rules 253-254, row 297) | `U_tt = -c**2 k**2 U` | `F_0 cos(c k t) + (V_0/(c k)) sin(c k t)` | disc membrane: `omega_(n,m) = c j_(n,m)/R`, first mode `2.4048255577 c/R` |
| Plate, Winkler, Boussinesq (rules 256-258, row 299) | `D k**4 W = Q`; `(D k**4 + K) W = Q` | `Q/(D k**4)`, `Q/(D k**4 + K)` | Kelvin functions (ker, kei) by contour / numeric |
| Free particle, cylindrical (rule 255) | radial Hamiltonian diagonalised by `H_m` | energy `hbar**2 k**2/(2 m_e)` | — |
| Dual integral equations, charged disc (rules 259-260) | mixed boundary data on a disc | Abel-type reduction (Sneddon), `A(k) = (2 V/pi) sin(k a)/k`, capacity `C = 8 epsilon_0 a` | `phi = (2 V/pi) integral (sin(k a)/k) J_0(k r) e**(-k abs(z)) dk` |
| Angular harmonic `u = f(r) e**(i n theta)` (rows 300-302) | `H_n{f'' + f'/r - n**2 f/r**2} = -k**2 F_n` | mode-by-mode reduction of 2-D Laplace, Poisson, heat, wave | eigenproblems: continuous `k` on the plane, `(j_(n,m)/R)**2` on a disc |
| Sommerfeld dielectric half-space (rule 261), seismic wavenumber integration (rules 280-282), diffraction (264-275) | kernel `J_m(k r)`, `m` = Hankel order of the source type | reflectivity / propagation kernels `x e**(i z sqrt(k**2 - kappa**2))` | discrete wavenumber `k_n = n 2 pi/L` with `omega - i gamma` (rule 281): a `Dht`-type plan |

The HST returns a typed `PdeReduction { order, ode_in_z_or_t (expr), boundary_transforms, inversion_plan }`; the **solve / ODE peers** solve the ODE (constant-coefficient in `z`, `t`; no new solver is needed), the HST substitutes and inverts. **Spherical problems**: the radial part of a 3-D problem with spherical symmetry is order `1/2` (`F_3`, the sine reduction), with `l`-fold harmonics order `l + 1/2` (spherical Bessel `j_l`, rule 182); the same table applies with `n = l + 1/2`. **Disc / cylinder with boundary conditions at `r = R`** use the finite Hankel transform (Dirichlet, Neumann, Robin: 7.8, rule 33) and the boundary term of rule 206.

## 10.10 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of `J_nu(x) = 0` (zero tables), of the Dini equation `kappa J_nu'(kappa R) + h J_nu(kappa R) = 0`, breakpoints of a piecewise profile | `j_(nu,m)`, `kappa_m`, disc / ring radii |
| Factor/expand engine | completing the square in `r**2`, expansion creating a table hit | Gaussian / Sonine exponents, `(r**2 + a**2)` forms |
| Matrix engine | orthogonality / symmetry checks of `T`, diagonal scalings, structured products | QDHT matrix, weight scalings |

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, depends_on_param, plan handles, orders
    ClassHstSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params }
for each $ppl P:
    stages = P.stage_list
    for each maximal stage run  [hankel | ihankel]* -> pointwise symbol m(k) -> [ihankel | hankel]*:
        build one SpectralOperator { symbol, order, conv, weights, grid }      # cancels transforms (self-reciprocity), folds constants, hoists the symbol
```

- **Beam / aperture / kernel classes** (`$param` waist `w_0`, aperture radius `a`, screening length): the class summary records the closed-form transform per order, its strip, its decay, the eigen flag; the Gaussian-beam family (rules 272-274: `e**(-r**2/w_0**2) -> (w_0**2/2) e**(-k**2 w_0**2/4)`, propagation multiplies by the paraxial phase `e**(-i k**2 z/(2 k_0))`, `w(z) = w_0 sqrt(1 + (z/z_R)**2)`) and Laguerre-Gauss modes (self-reciprocal, Gouy phase `(2p + l + 1) arctan(z/z_R)`) are exported as **closed-form propagators**.
- **Spectral steppers** (`u_(n+1) = ihankel(exp(-alpha k**2 dt) * hankel(u_n))`): the symbol is a closed form in `k`, hoisted out of the time loop; the QDHT matrix is built once and reused (Bessel zeros cached by `(nu, N)`); a quadratic nonlinearity computed in physical space is **not** a Hankel convolution (7.5): the plan keeps the physical-space product on the radial grid and transforms the result (no dealiasing statement is claimed beyond the QDHT band-limit condition C2).
- **Optical propagation pipelines** (`angular_spectrum`, `fresnel`, `lens`): `hankel -> multiply by e**(i z sqrt(k_0**2 - kappa**2)) -> ihankel` (rule 270) fuses into one spectral operator; the Fresnel chirp multiplication in `r` and the Hankel step are the paraxial propagator (rule 264); the plan states the evanescent cut-off `kappa > k_0` from the symbol.
- **Rotation-invariant / steerable layers** (rules 285-289): a radial filter parametrised by its Hankel transform; the **weights** `r dr` / `k dk` and the dimension constant enter the adjoint (10.1); Zernike / Fourier-Bessel moment features are `Series` plans.
- **Incremental behaviour**: editing one function invalidates only its HST, summary, plan and code; a tree rule patch invalidates only the plans that recorded the patched ordinals; a peer SHA change invalidates exactly the plans that used that peer; a change of the **default convention or default order policy** invalidates all keyed plans.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `hst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `hst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `hst_region` | `(request_id)` | matched profile; growth exponents (limits `$handle`) | no |
| `hst_rung[k]` | `(request_id, technique, attempt)` | region; sub-request results | no |
| `hst_convert` | `(leaf, from_conv, to_conv)` | matched leaf | no (pure, memoised) |
| `hst_unify` | `(profile hash, order)` | unification of 7.5.1 (MST hand-off) | no (pure, cached) |
| `hst_zeros` | `(nu, N)` | Bessel-zero table, `J_(nu+1)` at the zeros | no (pure, cached, single-flight) |
| `hst_plan_dht` | `(nu, N, R, kind)` | zero table, cost table | no (pure, cached) |
| `hst_handoff[e]` | `TecHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `hst_verify` | `(result_id)` | result; a different-route plan | no |
| `hst_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `hst_plan` | `(def_id, request, order, wish, tol, convention, O)` | verified results | no |
| `hst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `Ogata` and `Longman` as the two independent evaluations; the table route and the Mellin-Barnes route for the verification) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6; the losers are cancelled and their partial results kept in the memo cache. Independent **terms of a sum**, independent **target frequencies** and independent **angular harmonics** are independent tasks.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per tree SHA |
| Zero-table / QDHT-matrix / FFTLog-kernel publish | 1 atomic release store | once per `(nu, N, ...)` |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15 % for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16107` with `queue_full` detail). Hand-off tasks use their own bounded ring per peer. Zero-table tasks are single-flight per `(nu, N)`.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains; zero tables, QDHT matrices and FFTLog kernels follow the same rule.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic path** (the defining integral by adaptive Gauss-Kronrod between zeros, or Ogata for an analytic profile) while the optimised plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `HK_*` opcode group in the **extended `u16` block `0x0120..0x012F`** (**PENDING CONVENTION**: the sample ISA of interpreter-engine section 3.2 lists `0x01..0x60`; blocks are GST `0x70..0x7F`, IST `0x80..0x8F`, limits `0x90..0x9F`, series `0xA0..0xAF`, residues `0xB0..0xBF`, partial fractions `0xC0..0xCF`, sequences `0xD0..0xDF`, Fourier `0xE0..0xEF`, Laplace `0xF0..0xFF`, Z `0x0100..0x010F`, Mellin `0x0110..0x011F`, **Hankel `0x0120..0x012F` (this spec)**, functional approximation `0x0130..0x013F`).

| Opcode | Name | Meaning |
| :-: | :--- | :--- |
| `0x0120` | `HK_EVAL_CLOSED` | evaluate a closed-form transform program at a real `k > 0` |
| `0x0121` | `HK_CONV` | convention remap (scale / normalisation / weight of 7.2) applied to a program or buffer |
| `0x0122` | `HK_PROP` | property chain step (scale / weight / operator / order shift) |
| `0x0123` | `HK_ORDER` | order guard: `Re nu` in its validity range, order-shift step with the order bookkeeping (7.1) |
| `0x0124` | `HK_WINDOW` | window / existence guard: exponent in the power window, `alpha_r0`, `beta_rinf` conditions |
| `0x0125` | `HK_SPEC` | hypergeometric / Gamma-quotient evaluator (`1F1`, `2F1`, `I_nu`, `K_nu`) for the unified families |
| `0x0126` | `HK_BESSEL` | `J_nu`, `J_(nu+1)` evaluator (series / Hankel asymptotic) and Bessel-zero table lookup |
| `0x0127` | `HK_QDHT` | quasi-discrete Hankel matrix transform (primed coordinates, forward / inverse) |
| `0x0128` | `HK_DHT` | Baddour-Chouinard DHT and finite Hankel / Fourier-Bessel analysis and synthesis |
| `0x0129` | `HK_OGATA` | Ogata double-exponential quadrature for one or a batch of frequencies |
| `0x012A` | `HK_FFTLOG` | FFTLog / Siegman / Talman through the FST FFT plan (forward / inverse, bias and low-ringing offset) |
| `0x012B` | `HK_OSC` | adaptive oscillatory quadrature: Longman, Levin / Filon, contour rotation, Abel-FFT |
| `0x012C` | `HK_ADJOINT` | adjoint plan entry (10.1) |
| `0x012D` | `HK_STAMP` | involution / Parseval / pairing / quadrature check (debug and strict builds) |
| `0x012E` | `HK_RADIAL` | `n`-D radial reduction / angular-harmonic / Abel route (including the pre- and post-weights) |
| `0x012F` | `HK_DIST` | distribution / ring / window result: singular set + `pair(phi)` entry |

- **Tier-2**: stencils for `HK_ORDER` / `HK_WINDOW` guards, `HK_PROP` chains, `HK_BESSEL` (batched over `k`), the matrix-vector products of `HK_QDHT`.
- **Tier-3**: closed forms enter the sea-of-nodes graph (vectorisation of the Bessel and hypergeometric evaluators across `k` and across independent parameters); QDHT matrix products and FFTLog kernels are vectorised; spectral-operator pipelines fused (11.1).
- **Deopt**: a guard failure (`HK_ORDER`: an order outside its range; `HK_WINDOW`: a power outside the window without a `Continued` plan; a QDHT condition C1-C2 violated by a runtime extent; an FFTLog bias outside the window) raises `$deopt` to Tier-1, which evaluates the regular part / the safe plan; the plan is re-specialised in the background.

## 12.6 Determinism

HST node numbering is the AST id; region dense indices are assigned in post-order; singular sets and pole tables are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `HstTechnique` value among *verified* results, then smallest expression node count, then hash-cons id), never by completion order; sample points `k_j`, `r_j`, test-function parameters come from a **deterministic PRNG seeded by (node id, plan hash)**. **Discrete plans are bit-reproducible**: the plan choice comes from the cost model only; Bessel-zero tables are computed once per `(nu, N)` in extended precision (Newton on the McMahon start) and rounded; QDHT matrices use a fixed summation order; FFTLog twiddles are computed once per `(N, sign)`; parallel splitting only along independent target frequencies and batch entries. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, DISCRETE-HANKEL KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [k or r]) -> value` (closed form evaluated, series, expansion, or a discrete / numeric program) with its **order**, **convention label and weight**, result type, **region** (validity interval, window, strip) and exactness; `Distribution` / `Measure` results expose `pair(phi)` and the singular set; asymptotic results expose the order and remainder exponent | order and window guards (`HK_ORDER`, `HK_WINDOW`) and error `E16105` on violation |
| Derivative GST | `HstLeibnizPlan` and **weighted adjoint plans** (10.1), summaries with orders and windows | `conditions_ok` certificate; exact constants and weights of 10.1 |
| Weights Update & Backpropagation Engine ([`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)) | adjoint plans for rotation-invariant radial layers, Hankel spectral layers, QDHT layers (rules 285-287); parameter gradients of closed-form transforms | rules 1, 3, 5, 10 of 10.1 |
| Symbolic algebra / simplifier | expression handle + order + convention + type + region + stamp | stamp is never upgraded |
| `$std::signals` / `$std::advmath` | radial transforms for optics / acoustics / seismology, axisymmetric solvers (10.9), Bessel-zero tables, mode shapes, `err_bound`, `err_is_rigorous`, exactness class, seed | as above |
| Documentation / query tooling | the technique trail (`--emit=hk-trace`) including chosen conversions, order shifts and hand-offs | deterministic order |

## 13.2 VIR `hk.*` group (PENDING CONVENTION)

`hk.eval_closed`, `hk.conv`, `hk.prop`, `hk.order`, `hk.window`, `hk.spec`, `hk.bessel`, `hk.qdht`, `hk.dht`, `hk.ogata`, `hk.fftlog`, `hk.osc`, `hk.adjoint`, `hk.stamp`, `hk.radial`, `hk.dist`. These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*`, the IST's `integ.*`, the FST's `ft.*` and the MST's `mt.*` groups; they map one-to-one onto the opcodes of 12.5.

---

# 14. PUBLIC API (`$std::tree::hankel::shadow`)

```vetra
at $env:$path::$default <- "std.tree.hankel" get { "HankelTree", "HankelTreeBuilder", "HankelEmitter", "BesselBVPSolver", "HankelEpochGuard", "ExprDag" }
# TecConventionRegistry, TecPairIndex, TecConfig, TecHandoff: shared TEC classes, defined in the FST document (14, 10.0); the Hankel registry adds the labels of 7.2 and the involution reverse index of 6.9.

$struct: HstConfig {
    $field: TecConfig tec;                  # shared budgets and policies (ladder_budget, peel_budget, n_points, tol_stamp, duality_depth = involution budget, handoff_deadline_us, strict, convention_policy, allow_unverified)
    $field: TecConvention convention;       # default H-A (ca = 0, cb = 1)
    $field: HanConventionExt convention_ext;
    $field: f64 order_default;              # default order of a plain hankel(f, r, k): 0.0 (2-D radial profile)
    $field: f64 bessel_order_lo; $field: f64 bessel_order_hi;     # accepted Re nu interval, default (-1, 64)
    $field: u8  allow_abel;                 # 1 = return Abel-regularised (conditionally convergent) transforms
    $field: u8  allow_formal;               # 1 = slowly converging series / sums without a convergence claim as Formal
    $field: u32 max_region_nodes;           # safety cap, default 4_194_304
    $field: u32 inline_budget;              # callee inline threshold (VIR cost units)
    $field: u8  allow_numeric_fallback;
    $field: u8  native_ok;
    $field: u8  asym_order;                 # number of non-vanishing asymptotic terms returned (7.10.1)
    $field: u16 ogata_nodes; $field: u32 zeros_max; $field: u32 grid_n_max; $field: u16 quad_panels;
    $field: u8  order_shift_budget;         # default 4
    $field: f64 h_min;                      # smallest Ogata / log-grid step
    $field: u32 lanes_pow2;
    $field: u32 max_eval_text_bytes;
}

$cls: "HstRuleAutomaton" {                  # compiled RegexSet of transitions
    $static $method: "compile"(&HankelTree tree, &RegexLimits limits) -> $handle[Result[$own HstRuleAutomaton, HstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "HankelShadowTree" {                  # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[HstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"order_of"($self_ref, u32 request_node) -> &HanOrder;
    $mtd:"region_of"($self_ref, u32 request_node) -> &TecRegion;
    $mtd:"summary"($self_ref) -> &FunctionHstSummary;
}

$cls: "HstBuilder" {
    $static $method: "new"(&HankelTree tree, &HstRuleAutomaton automaton, HstConfig cfg) -> HstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[HankelShadowTree, HstError]];         # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[HankelShadowTree, HstError]];              # regex lexer path
}

$cls: "HstOrderAlgebra" {                   # 7.1, 7.7, 8.1: pure functions on HanOrder / HanWindow / exponent pairs
    $static $method: "standard"() -> HstOrderAlgebra;
    $mtd:"valid"($self_ref, &HanOrder nu, u8 purpose) -> bool;                          # purpose: 0 transform (Re nu > -1), 1 inversion (nu >= -1/2), 2 Plancherel (nu > -1)
    $mtd:"shift"($self_ref, &HanOrder nu, i8 delta) -> Result[HanOrder, HstError];       # +1 / -1 with validity check
    $mtd:"intersect"($self_ref, &HanWindow a, &HanWindow b) -> HanWindow;                # sums
    $mtd:"weight"($self_ref, &HanWindow a, f64 p) -> HanWindow;                          # r**p f: (mu_lo + p, mu_hi + p)
    $mtd:"exponents"($self_ref, &HanRegionExt a, u8 wrapper, f64 arg) -> HanRegionExt;   # (alpha_r0, beta_rinf) through the wrappers of 8.1
    $mtd:"existence"($self_ref, &HanRegionExt a) -> u8;                                  # strongest conv kind proven (L1, absolute, conditional, L2, none)
}

$cls: "HstUnifier" {                        # 7.5.1: special-function normal form (delegates the Gamma-quotient step to the MST unifier)
    $static $method: "new"(HstConfig cfg) -> HstUnifier;
    $mtd:"family"($self_ref, u32 profile_expr) -> Option[(u8 family, $arr[f64] params)];     # U1..U5 of 7.5.1
    $mtd:"transform"($self_ref, u8 family, &$arr[f64] params, &HanOrder nu) -> u32;          # result expression handle
}

$cls: "HstDhtPlanner" {                     # 7.11, 7.13
    $static $method: "new"(HstConfig cfg) -> HstDhtPlanner;
    $mtd:"zeros"($self_ref, f64 nu, u32 n) -> $handle[u32];                              # table of j_(nu,m), J_(nu+1)(j_(nu,m)); cached, single-flight
    $mtd:"plan"($self_ref, &HankApproxRequest req) -> HstDhtPlan;                         # cost model only; deterministic (the functional-approx tree decides, 10.7)
    $mtd:"design"($self_ref, &HankApproxReply rep) -> Result[HstDhtPlan, HstError];       # checks the reply against the Bessel constraints C1-C4 / H1-H4
    $mtd:"cost"($self_ref, u8 algo, u32 n, u32 n_freq) -> u64;
}

$cls: "HstPlanner" {
    $static $method: "new"(&HankelTree tree, &HstPeers peers) -> HstPlanner;
    $async $mtd:"plan"($self_ref, &HankelShadowTree hst, u32 request_node, f64 order, HstWish wish, f64 tol, u64 tc) -> $handle[Result[HstPlan, HstError]];    # stages D-E
}

$struct: HstPeers {                         # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle partial_fractions; $field: $handle limits; $field: $handle series; $field: $handle sequences;
    $field: $handle integral; $field: $handle residue; $field: $handle func_approx; $field: $handle solve; $field: $handle factor_expand; $field: $handle matrix;
    $field: $handle fourier; $field: $handle laplace; $field: $handle mellin; $field: $handle ode; $field: $handle pde;
}

$cls: "HstEmitter" {
    $static $method: "new"(&HankelEmitter emitter) -> HstEmitter;
    $async $mtd:"emit_vir"($self_ref, &HstPlan plan, u64 tc) -> $handle[Result[$buf[u8], HstError]];               # hk.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &HstPlan plan, u64 tc) -> $handle[Result[$buf[u8], HstError]];          # Tier-1 HK_* ops (0x0120..0x012F)
    $async $mtd:"emit_dht_kernels"($self_ref, &HstPlan plan, u64 tc) -> $handle[Result[$arr[u32], HstError]];      # Tier-2/3 kernel ids (QDHT matrix products, FFTLog, Ogata)
    $async $mtd:"emit_adjoint"($self_ref, &HstPlan plan, u64 tc) -> $handle[Result[HstPlan, HstError]];            # weighted adjoint plan of 10.1
}

$cls: "HstAsyncService" {                   # query-cached async front
    $static $method: "start"(&HankelTree tree, HstPeers peers, HstConfig cfg) -> HstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionHstSummary, HstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, f64 order, HstWish wish, f64 tol, u64 tc) -> $handle[Result[HstPlan, HstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, HstWish wish, f64 tol, u64 tc) -> $handle[Result[HstPlan, HstError]];     # $eval path, canonical-hash cached
    $async $mtd:"transform"($self_ref, TransformRequest req, u64 tc) -> $handle[Result[TransformReply, HstError]];               # IST- and MST-facing: kind 5
    $async $mtd:"radial_fourier"($self_ref, u8 n, u32 profile_expr, TecConvention fourier_conv, u64 tc) -> $handle[Result[TecResult, HstError]];   # FST-facing: radial n-D request (7.2)
    $async $mtd:"pde_reduce"($self_ref, u32 pde_request, u64 tc) -> $handle[Result[PdeReduction, HstError]];                     # 10.9
    $async $mtd:"leibniz_plan"($self_ref, u32 request_node, u32 wrt, u64 tc) -> $handle[Result[HstLeibnizPlan, HstError]];        # called by the derivative GST
    $async $mtd:"adjoint_plan"($self_ref, u64 plan_hash, u8 mode, u64 tc) -> $handle[Result[HstPlan, HstError]];                  # called by the derivative GST
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                     # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> HstPlanGuard;
    $mtd:"stats"($self_ref) -> HstStats;
}

$cls: "HstPlanGuard" {                      # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &HstPlan;
}

$struct: HstStats { u64 functions; u64 requests; u64 phf_hits; u64 rev_hits; u64 regex_candidates; u64 regex_verified; u64 conversions; u64 order_shifts; u64 handoffs;
                    u64 handoff_timeouts; u64 closed_forms; u64 abel_results; u64 distributions; u64 asymptotics; u64 series_plans; u64 dht_plans;
                    u64 numeric_plans; u64 stamp_failures; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `hst_request_lifecycle_fsm`

```vetra
$struct: $state_hst_unseen        { $id: 0; u64 def_id; }
$struct: $state_hst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_hst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_hst_region        { $id: 3; u32 requests; u32 limits_pending; }
$struct: $state_hst_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_hst_converting    { $id: 5; u32 leaf; u8 from_label; u8 to_label; }
$struct: $state_hst_continuing    { $id: 6; u32 poles_crossed; f64 target_mu; }
$struct: $state_hst_awaiting      { $id: 7; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_hst_verifying     { $id: 8; u32 result_id; u8 stamp_kind; }
$struct: $state_hst_planned       { $id: 9; u32 n_results; u64 cost_estimate; }
$struct: $state_hst_emitted       { $id: 10; u64 plan_hash; }
$struct: $state_hst_stale         { $id: 11; u64 old_plan_hash; u32 pins; }
$struct: $state_hst_failed        { $id: 12; str error_code; u32 node; }

$stmac: ($name <- "hst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_hst_unseen;

    $transition: ($from <- &$state_hst_unseen,      $to <- &$state_hst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_hst_classifying; }
    $transition: ($from <- &$state_hst_classifying, $to <- &$state_hst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_hst_matching; }
    $transition: ($from <- &$state_hst_matching,    $to <- &$state_hst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_hst_matching; }
    $transition: ($from <- &$state_hst_matching,    $to <- &$state_hst_region,      $guard <- (all_levels_matched == true))     { $current_state <- &$state_hst_region; }
    $transition: ($from <- &$state_hst_region,      $to <- &$state_hst_planning,    $guard <- (region_done == true))            { $current_state <- &$state_hst_planning; }
    $transition: ($from <- &$state_hst_planning,    $to <- &$state_hst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_hst_planning; }
    $transition: ($from <- &$state_hst_planning,    $to <- &$state_hst_converting,  $guard <- (convention_mismatch == true))    { $current_state <- &$state_hst_converting; }
    $transition: ($from <- &$state_hst_converting,  $to <- &$state_hst_planning,    $guard <- (conversion_done == true))        { $current_state <- &$state_hst_planning; }
    $transition: ($from <- &$state_hst_planning,    $to <- &$state_hst_continuing,  $guard <- (target_outside_window == true))  { $current_state <- &$state_hst_continuing; }
    $transition: ($from <- &$state_hst_continuing,  $to <- &$state_hst_planning,    $guard <- (poles_bookkept == true))         { $current_state <- &$state_hst_planning; }
    $transition: ($from <- &$state_hst_planning,    $to <- &$state_hst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_hst_awaiting; }
    $transition: ($from <- &$state_hst_awaiting,    $to <- &$state_hst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_hst_planning; }
    $transition: ($from <- &$state_hst_planning,    $to <- &$state_hst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_hst_verifying; }
    $transition: ($from <- &$state_hst_verifying,   $to <- &$state_hst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_hst_planning; }
    $transition: ($from <- &$state_hst_verifying,   $to <- &$state_hst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_hst_planned; }
    $transition: ($from <- &$state_hst_planning,    $to <- &$state_hst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_hst_failed; }
    $transition: ($from <- &$state_hst_planned,     $to <- &$state_hst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_hst_emitted; }
    $transition: ($from <- &$state_hst_emitted,     $to <- &$state_hst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_hst_stale; }
    $transition: ($from <- &$state_hst_stale,       $to <- &$state_hst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_hst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8321..E8328` ([`hankel-tree-container.md`](./hankel-tree-container.md) section 13: `HankelRuleNotFound` E8321, `HankelDomainViolation` E8322, `HankelCatalogCorruptError` E8328) are *tree-lookup* errors carried unchanged inside `HstError` details; regex `E9290..E9299` (carried inside `HstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails; the IST's `E16001..E16008`, limits `E16011..E16018`, residues `E16021..E16028`, series `E16031..E16038`, sequences `E16041..E16048`, partial fractions `E16051..E16058`, the FST's `E16061..E16068`, Laplace `E16071..E16078`, Z `E16081..E16088`, Mellin `E16091..E16098` and functional-approximation `E16111..E16118`.

> **PENDING CONVENTION**: `HstError` -> `E16101..E16108` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16101..E16108")
$enum: HstError : u16 {
    HstNoMethod,            # E16101: ladder exhausted with no closed form and numeric fallback disabled; Opaque profile without @hk_rule; special function or index-transform kernel with no bound evaluator; unrecognised unification family
    HstUndefined,           # E16102: no Hankel transform at this order (profile too singular at 0 or too slowly decaying, exponential growth, Re nu <= -1); orders mixed in a sum / product; no diagonal convolution at this order (7.5); an undefined distributional operation; a polynomial part in a rational spectrum
    HstVerifyFailed,        # E16103: every candidate result failed its stamp (involution / Parseval / pairing / quadrature mismatch, two numeric methods disagree)
    HstConventionError,     # E16104: unknown or unlabelled convention, cb <= 0, missing conversion or radial-atom rule, operands in conflicting weights (symmetric vs asymmetric) or Fourier conventions, radial dimension n missing
    HstDomainViolation,     # E16105: order outside its validity range (transform / inversion), evaluation outside the region or window without a Continued plan, at a pole or excluded point, at k <= 0; a failed boundary-term condition of the Bessel-operator rule; pointwise evaluation of a distribution; an FFTLog bias outside its window; a QDHT condition C1/C2 violated by the data
    HstTextError,           # E16106: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    HstBudgetExceeded,      # E16107: ladder budget, wall-time budget, Bessel-zero table / ogata_nodes / grid size / memory cap, build-queue backpressure or region-size cap exceeded
    HstHandoffFailed        # E16108: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: HstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }      # rung = HstTechnique where the failure occurred (255 = n/a)
$struct: HstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| `hankel(exp(r), r, k)`, `hankel(cosh(r), r, k)` (exponential growth) | `E16102` with a note recommending the modified kernel / Laplace |
| `hankel(1/r**3, r, k, order=0)` (`alpha_r0 = -3 < -nu - 2`: divergent at 0), `hankel(1, r, k)` without `allow_abel` | `E16102` (`H_0{1}` is `delta(k)/k` only as a typed `Regularised` result with `allow_abel`) |
| `hankel(f, r, k, order=-1.5)` | `E16105` (`Re nu <= -1`); order in `(-1, -1/2)` transforms but the pointwise inversion request is `E16105` |
| `hankel(f0, ..., order=0) + hankel(g1, ..., order=1)` | `E16102` (orders mixed in a sum) |
| `ihankel(hankel(f, order=1) * hankel(g, order=1), order=1)` (product of order-1 transforms; no diagonal convolution) | `E16102` with detail `HankNoDiagonalConvolution`; numeric Delsarte quadrature only with `allow_numeric_fallback` |
| `delta(r - a)/r * delta(r - a)/r` (product of equal singular supports) | `E16102` |
| `hankel_cycles(...)` combined with an H-A operand without a conversion rule for an atom | `E16104` |
| `cb <= 0` in an explicit convention; unlabelled convention in `$eval` text | `E16104` |
| `Delta_nu g` for a profile with `alpha_r0 <= -nu` (boundary term does not vanish) outside a finite interval | `E16105` (inside a finite interval: the finite-Hankel rule with the boundary term) |
| evaluation of a power-law result at `mu` outside `(-nu - 1, 1/2)` without a `Continued` plan; at a pole `mu = -nu - 1 - 2n` | `E16105` (regular part and principal part in the detail) |
| FFTLog with bias `q` outside `(-nu - 1, 1/2)`; QDHT with `f(R)` above the truncation tolerance | `E16105` |
| stamp mismatch beyond `tol_stamp`, two numeric methods disagree | `E16103`; candidate discarded, ladder continues first |
| `$eval` text too long / un-lexable | `E16106` |
| 256 rung applications used, `zeros_max` / `grid_n_max` exceeded | `E16107` (numeric fallback still available) |
| mandatory limits / MST / FST call timed out | `E16108` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { HstDir, HstReqKind, HstNodeKind, HstMatchSource, HstTechnique, HstExact, HstWish, HstOrderKind, HstConvKind, HstAlgo, HstFlag, HstError },
    $struct: { HstNodeHot, HstNodeCold, HanOrder, HanWindow, HanRegionExt, HanConventionExt, HstPlan, HstDhtPlan, FunctionHstSummary, HstConfig, HstPeers,
               HankApproxRequest, HankApproxReply, HstErrorDetail, HstMatchError, HstStats,
               $state_hst_unseen, $state_hst_classifying, $state_hst_matching, $state_hst_region, $state_hst_planning, $state_hst_converting,
               $state_hst_continuing, $state_hst_awaiting, $state_hst_verifying, $state_hst_planned, $state_hst_emitted, $state_hst_stale, $state_hst_failed },
    $cls:    { HstRuleAutomaton, HankelShadowTree, HstBuilder, HstOrderAlgebra, HstUnifier, HstDhtPlanner, HstPlanner, HstEmitter, HstAsyncService, HstPlanGuard },
    $stmac:  { hst_request_lifecycle_fsm }
};
```

All numeric values below were checked in pure Python 3 (no third-party libraries): Simpson quadrature of the defining integrals with `J_nu` from the power series (`x < 14`) and Hankel's asymptotic expansion (`x >= 14`), a Lanczos complex Gamma, Newton iteration for Bessel zeros, exact-form identities. Quoted digits are those of the formula; "quad" is the independent defining integral.

## 17.1 Example A — a class with a `$param` field: transform, energy, parameter derivative, convention and weighted adjoint

```vetra
$cls: "GaussProfile" {
    $field: $param[float64] a;                                                              # a > 0 by the guard
    $mtd:"spectrum"($self_ref, f64 k) -> f64 { $ret hankel(exp(-self.a * r**2), r, k, order=0); }
    $mtd:"energy"($self_ref) -> f64 { $ret integrate(exp(-self.a * r**2)**2 * r, r, 0, $inf); }          # Plancherel route
    $mtd:"d_spectrum"($self_ref, f64 k) -> f64 { $ret diff(hankel(exp(-self.a * r**2), r, k, order=0), self.a); }
}
```

| id | request / flat line | class | technique / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `pow/2 V C2` -> `Q`; `mul/2 Cm1 ...`; `call:exp/1 Q` | `K16` | catalog row `Gaussian e**(-a * r**2) (nu = 0, Re(a) > 0) -> (1/(2a)) e**(-k**2/(4a))`, convention H-A, order guard `0 == 0` | `PhfExact` | `Tabulated` |
| 2 | request `spectrum`: `Cont1D`, order 0, forward | — | region: `k > 0`; `alpha_r0 = 0`, `beta_rinf = +inf`, `conv = L1(r dr)`, `strip_sigma = +inf` (Gaussian decay), eigen test fails except at `a = 1/2` (flag `Eigen` not set), flags `Real`, `Positive` | — | `Symmetry` (`F(0) = int f r dr = 1/(2a)`; `k**(-0) F` even) |
| 3 | request `energy` | — | `integral e**(-2 a r**2) r dr = 1/(4a)`; **Plancherel** counterpart `integral F**2 k dk` | `Structural` | `Parseval` |
| 4 | request `d_spectrum` | — | derivative GST differentiates the result expression in `a` (certificate 0: the region does not depend on `a`, 10.1) | `Handoff` | `Quadrature` |

For `a = 2`, `k = 1.5`: `spectrum =` **0.1887099005** (defining integral `0.1887099005`, difference `3.3e-12`). `energy =` **0.125**; the quadrature of `integral e**(-4 r**2) r dr` is `0.12500000008`, the Hankel side `integral F**2 k dk = 0.12500000000033`. `d_spectrum = F(-1/a + k**2/(4a**2)) =` **-0.0678176205** (central difference of the defining integral `-0.0678176205`, `8e-12`). **Convention H-D** (2-D angular, `ca = 1`): the same request in the FST's n-D form `F_2{e**(-a r**2)}(k) = 2 pi F_0(k) = (pi/a) e**(-k**2/(4a)) = 1.1856992741` (`2 pi * 0.1887099005 = 1.1856992741`). **Weighted adjoint** (10.1 rule 1): with `f = e**(-r**2/2)`, `g = e**(-k**2)` and `T = 2 pi H_0` (H-D): `<T f, g> = integral 2 pi e**(-k**2/2) e**(-k**2) k dk = 2 pi/3 = 2.0943951024`; the adjoint `T^* g(r) = 2 pi integral g J_0(k r) k dk` gives `<f, T^* g> = 2.0943951150` (quadrature, `1.3e-8`), i.e. `T^* = (2 pi)**2 T^(-1) = 2 pi H_0` as the registry states; a plan that dropped the weights `r`, `k` would not reproduce `2 pi/3`. Convention H-A, order 0, type `Function`, space `L1(r dr)` (also `L2`), exactness `Symbolic`. The class summary marks `spectrum` and `d_spectrum` as symbolic in `a` with the region independent of `a`; the guard `a > 0` becomes an `HK_WINDOW` guard unless the `$param` range annotation proves it (strict mode raises `E16105` at plan time otherwise).

## 17.2 Example B — composite recognition: scale, weight and Bessel-factor fusion; special-function unification

```vetra
$fn: "compose"(f64 k) -> f64 {
    $let: y1 = hankel(r * exp(-3 * (2*r)**2), r, k, order=1);               # scaled, order-1 weighted Gaussian
    $let: y2 = hankel(exp(-r**2) * besselj(0, 2*r), r, k, order=0);          # Bessel-Gauss
    $ret y1 + y2;                                                            # E16102 if the orders differ: here y1 and y2 are separate results
}
```

| id | flat lines (bottom-up) | class / fusion | chain | `src` |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `mul/2 C2 V` -> `L`; `pow/2 L C2` -> `Q`; `mul/2 Cm1 ...`; `call:exp/1 Q` -> `Gq`; `mul/2 V Gq` | `Fscale` | **two derivations**: (a) fused weighted-Gaussian row `r**nu e**(-a r**2)` at `nu = 1`, `a = 12`: `k/(2a)**2 e**(-k**2/(4a)) = k/576 e**(-k**2/48)`; (b) scale rule (alpha = 2) on `h(r) = r e**(-3 r**2)` (weighted Gaussian `a = 3`, `T h = k/36 e**(-k**2/12)`) with `f = h(2 r)/2`: `(1/2)(1/alpha**2) T h(k/alpha) = (1/2)(1/4)(k/2)/36 e**(-k**2/48) = k/576 e**(-k**2/48)` | `RegexFusion` -> `PhfExact` |
| 2 | `call:exp/1 Q` -> `Gq`; `call:besselj/2 C0 L` -> `Pb`; `mul/2 Gq Pb` | `Kbg` | Bessel-Gauss row: `(1/(2a)) e**(-(k**2+b**2)/(4a)) I_0(b k/(2a))`, `a = 1`, `b = 2`, order of the factor `0` equals the request order (verify) | `RegexFusion` |

Values: `k = 3`: `y1 = 3/576 e**(-9/48) = 0.0043178600` (defining integral `0.0043178600`); `k = 1.5`: `y2 = (1/2) e**(-(2.25+4)/4) I_0(1.5) = 0.1725859660` (defining integral `0.1725859660`). **Unification (7.5.1)**: the same profile `e**(-a r**2)` at order **1**, `a = 0.5`, `k = 1.1` is not row 82 (order guard fails) but row 83, or equally the U1 family at `nu = 1`, `mu = 2`: `k Gamma(3/2)/(4 a**(3/2)) 1F1(3/2; 2; -k**2/(4a)) = 0.4431781325`, row 83 `(sqrt(pi) k/(8 a**(3/2))) e**(-k**2/(8a)) (I_0 - I_1)(k**2/(8a)) = 0.4431781325`, defining integral `0.4431781325`; U1 with `mu = 3`, `nu = 0` (profile `r e**(-r**2)`, `k = 1.5`): `0.1759633160` both; U2 at `nu = 0`, `mu = 1`, `a = 1`, `k = 0.6`: `2F1(3/2, 2; 1; -k**2/a**2)` form `0.7603202845` = row 145 `(2 a**2 - k**2)/(k**2 + a**2)**(5/2)` = quadrature `0.7603202845`; and a general-order check of the extended row `e**(-a r)` at `nu = 1/2`, `a = 1.3`, `k = 0.8`: row `0.3086288980` (quadrature `0.3086288983`). Orders `0` for the result of 2 and `1` for the result of 1 differ, so the sum `y1 + y2` is **not** planned as a Hankel sum: the engine evaluates the two requests separately and the addition happens in ordinary arithmetic (a `Hankel sum` across orders would be `E16102`).

## 17.3 Example C — equality marker, failing marker, power laws and the Abel sense

```vetra
$let: s1 = hankel((2*besselj(1, r)/r)**2, r, k);                  # squared jinc: equality marker
$let: s2 = hankel(besselj(1, r)/r * besselj(1, 2*r)/r, r, k);     # two jinc factors, a != b: marker fails
$let: s3 = hankel(1/r, r, k, order=0);                            # self-reciprocal power, Abel sense
$let: s4 = hankel(besselj(0, r)/(r**2 + 1), r, k);                # Hankel-Weber addition row
```

| id | flat lines | class | rule / chain | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `call:besselj/2 C1 V` -> `Pb`; `div/2 Pb V` -> `Fjinc`; `mul/2 Fjinc =` | `K(2*J_1(a*r)/(a*r))**2` | equality marker true (hash-cons equal factors) -> closed row `(4/(pi a**2))(arccos(k/(2a)) - (k/(2a)) sqrt(1 - (k/(2a))**2))`, `k < 2a`; the generic route gives the same through the 2-D product theorem `(1/(2 pi))(2/a**2)**2 A_lens` | `RegexFusion` (`=`) | `Quadrature` + `Parseval` |
| 2 | `div/2 Pb V` (radius 1) -> `Fjinc1`; `div/2 Pb V` (radius 2) -> `Fjinc2`; `mul/2 Fjinc1 Fjinc2` | marker **fails** (`a != b`) | general 2-D radial product theorem (`nu = 0`): `(1/(2 pi a b)) A_lens(a, b; k)` with the lens area `a**2 arccos((k**2+a**2-b**2)/(2 k a)) + b**2 arccos((k**2+b**2-a**2)/(2 k b)) - (1/2) sqrt((-k+a+b)(k+a-b)(k-a+b)(k+a+b))` | `Structural` | `Quadrature` |
| 3 | `div/2 C1 V` -> `Pw` (`mu = 0`) | `K14` / `K15` (power row, `mu = 0`) | `1/k`, window `(-1, 1/2)` contains `0`; **Abel** typed; eigen flag (`1/r <-> 1/k`) | `PhfExact` | `Symmetry` + `Quadrature` |
| 4 | `call:besselj/2 C0 V` -> `Pb`; `add/2 Q C`; `div/2 Pb Q` | row 154 (intended reading) | `I_0(b min(a, k)) K_0(b max(a, k))`, `a = b = 1` | `RegexFusion` | `Quadrature` |

Values (`a = 1`): **1.** `k = 0.8`: `1.0092631509`; defining integral to `R = 600`: `1.0092632988` (difference `1.5e-7`, the truncation of the tail `O(1/R**2)`). **2.** `b = 2`, `k = 1.5`: `(1/(2 pi * 2)) A_lens = 0.1903930691`, defining integral `integral_0^3000 J_1(r) J_1(2 r) J_0(1.5 r) dr/r = 0.1903930688` (difference `2.6e-10`). **3.** `nu = 0`, `k = 2`: `1/k = 0.5`; Abel-damped `integral e**(-eps r) J_0(2 r) dr = 1/sqrt(eps**2 + 4)`: quadrature `0.4999902321`, closed `0.4999902347` at `eps = 0.0125`; and the jinc (row `J_1(a r)/r -> H(a - k)/a`) at `k = 0.5`: Abel-damped `0.950265, 0.975099, 0.987545` at `eps = 0.04, 0.02, 0.01` (linear in `eps`), Richardson `0.99999` against `1/a = 1`. **4.** `k = 0.5`: `I_0(0.5) K_0(1) = 0.4477524887`; defining integral to `R = 400`: `0.4477494223` (tail `3e-6`). The catalog row prints this result garbled (5.4 observation (d)); the engine uses the reading verified here. A power outside the window (for example `r**2` at `nu = 0`, `mu = 3`) takes the **continued** row with `window.kind = 3`: `Gamma((nu+mu+1)/2)/Gamma((nu-mu+1)/2)` has `1/Gamma(-1) = 0`, so `H_0{r**2}` is a distribution supported at `k = 0` (reported, not evaluated).

## 17.4 Example D — `$eval` text: forward, convention conversion, inverse by the involution, two routes

```vetra
$eval("hankel(exp(-r)/r, r, k, order=0)")           # Yukawa
$eval("H_C{exp(-pi*r**2)}(rho)")                     # cycles convention, order 0
$eval("ihankel(1/sqrt(k**2 + 1), k, r, order=0)")    # inverse by the involution
```

Tokens: `KEYWORD hankel`, `OP (`, `IDENT exp`, ... , `KEYWORD order`, `OP =`, `NUMBER 0`; the second text is a catalog-style request (`H_C{...}(rho)`: convention H-C parsed from the subscript, order 0 by default); the canonical token-stream hash keys the plan cache. **1.** `exp(-r)/r`: `div/2 E V` -> `Kyukawa` (rows `e**(-a r)/r`; order 0 guard): `1/sqrt(k**2 + a**2)`, `a = 1`, `k = 0.75`: **0.8**, defining integral `0.8000000000` (the integrand `e**(-r) J_0(k r)`; the profile has `alpha_r0 = -1 > -2`, `beta_rinf = +inf`: `L1(r dr)`). **2.** H-C: the Gaussian row converted by 7.2 (`c = 2 pi`, `m = 2 pi`) reads `(pi/a) e**(-pi**2 rho**2/a)`, `a = pi`: `e**(-pi rho**2)`; `rho = 0.6`: **0.3227189833**, defining integral `2 pi integral e**(-pi r**2) J_0(2 pi rho r) r dr = 0.3227189833` (self-reciprocal in this convention: eigen flag `+1` after the scale rule). **3.** inverse: the transform-side text `1/sqrt(k**2 + 1)` at order 0 hits the **involution reverse index** (6.9) on the Yukawa row (`PhfReverse`): `e**(-r)/r`. Two routes (7.10.2): (i) table / involution; (ii) a different-route stamp: the forward quadrature of the result at `k = 0.75` returns `0.8` (`RoundTrip` through route 3 of the ladder, the forward engine on the result), and an independent **Abel-damped numerical inverse** at `r = 1`: `integral_0^inf k J_0(k) e**(-eps k)/sqrt(k**2 + 1) dk = 0.378114, 0.373218, 0.370604` at `eps = 0.04, 0.02, 0.01`, two-step Richardson `0.3678795` against `e**(-1) = 0.3678794412` (the inverse is conditionally convergent: the profile `e**(-r)/r` is not in `L2(r dr)` near 0, so no Plancherel stamp is available and the engine says so: the stamp is `Quadrature`, `n_points = 3`).

## 17.5 Example E — asymptotics, moments and Fourier-Bessel series

`hankel(exp(-a*r), r, k)` with `asym_order = 2`: small-`r` expansion `c_0 = 1`, `c_1 = -a`, `c_2 = a**2/2`, `c_3 = -a**3/6`. At `nu = 0` the terms with `(nu - n)/2 in {0, -1, -2, ...}` (`n = 0, 2, 4, ...`) vanish (the even powers are the smooth ones), so the first terms are `n = 1` and `n = 3`: `F_0(k) ~ a/k**3 - 1.5 a**3/k**5 + O(k**(-7))` (`1.5 = -(1/6) * 2**4 Gamma(5/2)/Gamma(-3/2)` with the sign of `c_3`); `decay_k = 3`. At `a = 1`, `k = 20`: exact `a/(k**2 + a**2)**(3/2) = 1.2453271e-4`; one term `1.25e-4` (rel `3.7e-3`); two terms `1.2453125e-4` (rel `1.2e-5`); remainder exponent `7` stated. Small `k`: `F_0(0) = 1/a**2` (zeroth moment, row 187; equals `a/(0 + a**2)**(3/2)`). The **edge rule** on the disc: `H_0{H(1 - r)} = J_1(k)/k` decays like `k**(-3/2)`; `(1 - r**2) H(1 - r)` like `k**(-5/2)` (`2 J_2(k)/k**2`, row 199). **Series**: `f = 1 - r**2` on `(0, 1)`, `nu = 0`: `c_m = 8/(j_(0,m)**3 J_1(j_(0,m)))`, 400 terms at `r = 0.3` give `0.9099999965` (exact `0.91`); measured coefficient rates in 7.8 (`m**(-5/2)`, not the catalog's `m**(-3/2)`).

## 17.6 Example F — discrete and numerical requests: QDHT, Ogata, FFTLog line integral, Mellin multiplier

```vetra
$let: Fk = qdht(f_samples, nu=0, R=6.0);                 # Dht: f = exp(-r**2/2) on r_m = j_(0,m) R / S
$let: v  = ogata(r * exp(-r), k=2.0, nu=0);              # Oscillatory: single frequency
$let: Fl = fftlog(f_logsamples, nu=0, q=0.0);            # LogGrid, bias 0
```

- **QDHT** (7.11): `N = 48`, `R = 6`, `S = j_(0,49) = 153.1534580`, `f = e**(-r**2/2)`: `max abs(T**2 - I) = 4.46e-9`; the transform `F' = (R**2/S) T f'` reproduces `e**(-k_m**2/2)` at the 48 nodes to `1.06e-9`; Plancherel `(2/R**2) sum_m F(k_m)**2/J_1(j_m)**2 = 0.4999999999999547` against `integral f**2 r dr = 1/2`. The planner records: `C1` `f(R) = e**(-18) = 1.5e-8` (truncation), `C2` `F(V)` with `V = S/R = 25.5` (`e**(-325)`), `N`.
- **Ogata** (7.13): `f = r e**(-r)`, `k = 2`, `nu = 0`: exact (row 145) `(2 - k**2)/(k**2 + 1)**(5/2) = -0.0357770876`; `N = 80` nodes: `h = 0.2`: `0.00637` (wrong), `h = 0.1`: `-0.03516391`, `h = 0.05`: `-0.03577710` (abs. error `1.5e-8`); the difference between `h = 0.1` and `h = 0.05` is `6.1e-4`, so the halving rule would continue (the next halving was not run here). Weights by the Wronskian `w_k = 2/(pi j_(0,k) J_1(j_(0,k))**2)`.
- **FFTLog kernel / Mellin-Barnes** (7.9, 7.13): `f = e**(-r**2/2)`, `nu = 0`, `k = 1.3`, line `c = 1`: `(1/(2 pi)) integral M[J_0](s) M[f](2 - s) k**(-s) dt = 0.4295573582` (trapezoid `h = 0.05`, `abs(t) <= 60`) against `e**(-k**2/2) = 0.4295573582`; `abs(M[J_0](1 + 3 i)) = 1.0000000000` (unitary at zero bias); `abs(u(0.3 + 2.5 i)) = 1.305` (not unitary at `q = 0.3`).
- **Mellin multiplier**: `f = r**nu e**(-r**2/2)`, `nu = 1/2`, `s = 0.7`: `M[F_nu](s) = 2**((s+nu)/2 - 1) Gamma((s+nu)/2) = 1.1285966811` and `M[J_nu](s) M[f](2 - s) = 1.1285966811`.
- **Zeros**: `j_(0,1) = 2.4048255577`, `j_(0,2) = 5.5200781103`, `j_(0,3) = 8.6537279129`, `j_(1,1) = 3.8317059702`, `j_(1,2) = 7.0155866698` (Newton on the McMahon start, `1e-14`).

## 17.7 Example G — radial n-D hand-off, Bessel operator and order-shift rules

| Request | Route | Value |
| :--- | :--- | :--- |
| FST -> HST `RadialND`, `n = 3`, `g = e**(-r)`, convention FST-A | `nu = 1/2`: `F_3 = (2 pi)**(3/2) k**(-1/2) H_(1/2){r**(1/2) e**(-r)}(k)`; the half-integer kernel reduces to `sqrt(2/(pi k)) integral r**(1/2) f sin(k r) dr`; pair row `3D: e**(-a r) -> 8 pi a/(k**2 + a**2)**2` | `k = 1`: `6.2831853072` (quadrature of the Hankel form `6.2831853072`; row `2 pi`) |
| `n = 4`, `g = e**(-r**2/2)`, FST-A | `nu = 1`: `F_4 = (2 pi)**2 k**(-1) H_1{r e**(-r**2/2)}`; weighted-Gaussian row (`nu = 1`, `a = 1/2`): `k e**(-k**2/2)` | `k = 1.3`: `16.9582447725` both, `= (2 pi)**2 e**(-k**2/2)`; **dimension shift** `F_4 = -(2 pi/k) d/dk F_2` with `F_2 = (pi/a) e**(-k**2/(4a))` gives `(pi/a)**2 e**(-k**2/(4a))`, exact |
| Bessel operator, `nu = 0`, `f = e**(-a r**2)`, `a = 0.7`, `k = 1.2` | `Delta_0 f = (4 a**2 r**2 - 4 a) e**(-a r**2)`, multiplier `-k**2` | `-0.6150111770` both (defining integral of `Delta_0 f`; `-k**2 F_0`); boundary term `r(f' J_0 - k f J_0') -> 0` holds (`alpha_r0 = 0 > -nu`) |
| derivative-shift (rule 7): `H_0{r**(-1) (r f)'} = k H_1{f}`, `f = e**(-r**2/2)`, `k = 1.1` | `Weight`/`Operator`, order `0 -> 1` | `0.4874959458` both (`(1 - r**2) e**(-r**2/2)/r` against `k H_1{f}`, row 83 form `a = 1/2`); the `H_1` side by the defining integral `0.4874959458` |
| Laguerre-Gauss, `nu = 0`, `n = 1`, `k = 1.2` | eigenfunction, eigenvalue `-1` | `0.2141709926` both |

## 17.8 Example H — no diagonal convolution, generalised translation and order-shift adjoints

`ihankel(hankel(f) * hankel(g))` at `nu = 0` with `f = g = e**(-r**2/2)`: the product `F_0 G_0 = e**(-k**2)` is the transform of the **Hirschman convolution** `(f # g)(x) = integral (T_x f)(y) g(y) y dy` (`nu = 0`, `T_x f(y) = (1/pi) integral_0^pi f(sqrt(x**2 + y**2 - 2 x y cos t)) dt`), which equals `(1/(2 pi))` times the 2-D convolution: closed form `e**(-x**2/4)/2`; at `x = 1.2`: `0.3488381630`, the Delsarte double integral `0.3488381671` (difference `4e-9`); `H_0{f # g}(1) = F_0(1) G_0(1) = e**(-1) = 0.3678794412`; with the 2-D convolution of rule 9 `H_0{f ** g} = 2 pi F_0 G_0 = 2 pi e**(-k**2)` (`f ** g = pi e**(-r**2/4)`, whose transform is `2 pi e**(-k**2)`). The same request at **order 1** is the planned diagnostic: `F_1 G_1 = k**2 e**(-k**2)` carries the factor `k**(2 nu)` of 7.5 item 1 and is **not** the transform of any `f # g`: `E16102` (detail `HankNoDiagonalConvolution`) unless `allow_numeric_fallback`. **Order-shift adjoint**: `D_0^+ f = (1/r)(r f)'` and `(D_0^+)^* = -d/dr` on order-1 functions (10.1 rule 8): `f = e**(-r**2/2)`, `g = r e**(-r**2)`: `<D_0^+ f, g> = 0.1111111111 = -<f, g'>`.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16107` (region cap) |
| Stage B match | `O(region)` PHF probes (forward and reverse) + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16101`, `HstMatchError` |
| Stage C region | `O(region)` interval arithmetic + `O(s)` peer limit queries | region arrays | per request | `E16102`, `E16105` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)`; property chain `O(wrapper depth)` | memo DAG | tasks per request, speculative races | `E16101`, `E16107`, `E16108` |
| Order / window algebra | `O(1)` per wrapper | none | pure | `E16102`, `E16105` |
| Convention conversion | `O(result size)` symbolic substitution | none | memoised, pure | `E16104` |
| Unification | `O(g log g)` for `g` Gamma factors (MST hand-off) | normal form | single-flight per profile hash | `E16101` |
| Bessel-zero table | `O(N)` Newton iterations, each `O(c_J)` | `16 N` bytes | single-flight per `(nu, N)` | `E16107` |
| QDHT execution | `2 N**2` flops (matrix-vector); build `N**2 c_J` once | `8 N**2` bytes | batch parallel | `E16105`, `E16107` |
| Ogata | `N_O (c_J + c_f + 20)` per frequency | `O(N_O)` | per frequency | `E16107` |
| FFTLog | `5 N log2 N` flops + `N c_G` kernel (cached) | `O(N)` | batch / sub-transform parallel | `E16105`, `E16107` |
| Oscillatory (Longman / Levin / Filon) | `Z * 15 (c_J + c_f)` per frequency | `O(Z)` | per frequency | `E16107` |
| Stage E verify | `O(n_points)` peer evaluations, or one different-route plan | stamp record | per result | `E16103` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16106` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `hankel_transform` / `inverse_hankel_transform` | Mathematica `HankelTransform` / `InverseHankelTransform` | Numerical libraries (Hankel-transform packages, FFTLog, QDHT codes) | **Vetra HST** |
| :--- | :--- | :--- | :--- | :--- |
| Order of the transform | an argument | an argument | a parameter of the kernel | **first-class on every node and result, validity windows, order-shift rules that change it exactly by 1 (7.1, 7.3)** |
| Conventions and weights | one (standard) | one (standard) | each package its own | **registry H-A..H-E with exact conversion and the radial-atom rules (7.2)** |
| Radial Fourier equivalence | manual | manual | manual | **exact reduction both ways with the FST in any Fourier convention (7.2, 10.8)** |
| Convolution | not provided | not provided | not provided | **states that no diagonal form exists except `nu = n/2 - 1`; Delsarte / Hirschman form planned (7.5)** |
| Special-function pairs | table of closed forms | table of closed forms | not symbolic | **five parametric families with Gamma cancellation (7.5.1)** |
| Asymptotics | not a request | not a request | n/a | **first-class with vanishing terms, edge rule and remainder exponent (7.10.1)** |
| Numerical transform | none | numeric integration | QDHT, Ogata, FFTLog, Longman | **method chosen by the functional-approximation tree with explicit conditions C1-C4 / H1-H4 and a second-method stamp (7.11-7.14)** |
| Adjoint / gradient | n/a | n/a | n/a | **exact weighted adjoint rules (10.1)** |
| Axisymmetric PDEs | not part of the transform | not part of the transform | not part of the library | **Hankel-space reduction with ODE hand-off (10.9)** |
| Compile-time planning / caching | none | none | none | **phase 5.16, query-cached, EBR plans** |
| Peer engines | internal | internal | none | **typed async hand-offs (10)** |

This table characterises typical documented behaviour of other systems for orientation only; it is not a benchmark and the HST is a design.

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion.
2. **The order is part of the key**: a fixed-order row is never a hit at another order (6.4, 7.4); four profile texts occur at two or three orders in the catalog (5.4).
3. **A Hankel result has an order, a convention, a weight and a region**; a result without them does not exist (`E16102` otherwise).
4. **Orders never mix in a sum**; order shifts consume a wrapper (7.1); `nu = -1` is not transformable.
5. **There is no translation, modulation or simple convolution rule**; the engine says so (7.5), it never extends the Fourier rules.
6. **The inverse is the forward engine**: no inverse subtree; the involution budget is one (7.3, 6.9); a plan returning a result that is not its own involution stamp fails.
7. **Radial atoms scale with `c**(-2)`** in conversions, not `c**(-1)` (7.2).
8. **Weights are part of the adjoint** (`r dr`, `k dk`); unitary conventions are self-adjoint only in those weights (10.1).
9. **Abel typing is explicit**: conditionally convergent rows (`sin(a r)/r`, `(r**2 + a**2)**(-1/2)`, `r**(-1/2)` at `nu = 1/2`, power rows near `1/2`) are `Regularised`, never `Function` with a pointwise claim.
10. **Powers outside the window are continued results** with the pole / zero bookkeeping (7.6), and `r**(nu + 2n)` have transform zero on `k > 0` with a distribution at `k = 0`.
11. **The Bessel-operator rule needs its boundary term**: it fails with `E16105` unless `alpha_r0 > -nu` and decay hold, or the finite-Hankel rule supplies the term (7.3).
12. **`hankel1`, `hankel2`, Hankel matrices and Hankel contours are not transforms** (route `DIS`, 6.7).
13. **QDHT conditions C1/C2 are checked against the data** (truncation at `R`, band-limit at `V = S/R`); a violation is `E16105`, not a silent aliasing.
14. **FFTLog bias lies in `(-nu - 1, 1/2)`**; `q = 0` is unitary, `q != 0` is not (7.13, 10.1).
15. **Numerical results state method, nodes and bound**, are never `Symbolic`, and a second method of a different family confirms them (7.14).
16. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
17. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog round trip** | for every pair row with concrete constants, `H(H f) = f` through a *different* route (table vs involution vs Mellin-Barnes vs numeric); failures block the tree build |
| **Order guard** | every fixed-order row is a hit only at its order; the four order-differing groups of 5.4 resolve by order; mixed-order sums raise `E16102` |
| **Convention algebra** | `H-A -> H-C -> H-D -> H-B -> H-A` is the identity on result and weights; the radial atom rules pass the pairing stamp; the n-D reduction equals the FST in conventions A-D for `n = 1, 2, 3, 4` |
| **Property engine** | each rule of 7.3 on the worked rows (P03.C04) and random Gaussians / disks; termination on adversarial wrapper stacks within `ladder_budget`; no order oscillation; involution never applied twice on a path; confluence of scale with weights and with `Delta_nu` |
| **Bessel operator** | `H{Delta_nu f} = -k**2 F` against the defining integral on profiles with and without the boundary term; finite-Hankel boundary term of rule 206 |
| **Self-reciprocal** | Laguerre-Gauss eigenvalues `(-1)**n` for `n <= 8`, `nu in {0, 1/2, 1, 3/2, 2}`; `1/r`; Gaussian at `a = 1/2` |
| **Windows and existence** | the existence table of 7.7 against numeric convergence for power laws, `r**p J_mu` products and edge singularities; edge rule `k**(-mu-3/2)` against the disc / Sonine rows |
| **Special-function unification** | U1-U5 reproduce the catalog rows (50 rows, 7.5.1); Gamma cancellation cases; the `1F1` / `2F1` rows against quadrature |
| **Asymptotics** | rule 57 against the exact rows `e**(-a r)`, Yukawa, disc, Sonine; vanishing terms; remainder exponents |
| **Series** | Fourier-Bessel / Dini coefficients and Parseval (7.8); **measured coefficient rates against 7.8** (and the catalog statement of rule 237 reported); boundary term of rule 206 |
| **Discrete** | QDHT `T**2 = I` defect and transform error vs `N`, `R` (C1-C4); raw-sample adjoint identity; Baddour-Chouinard orthogonality; zero tables vs known `j_(nu,m)` |
| **Numerics** | Ogata convergence in `h` and the halving rule; FFTLog against the Mellin line integral (bias window, low-ringing, wrap-around); Longman against Ogata; Levin / Filon error independent of `k`; Abel-FFT at `nu = 0` |
| **Adjoint** | `<A x, y> = <x, A^* y>` in the stated weights for every operator of 10.1 (continuous, series, QDHT, multiplier, order-shift); finite-difference check of parametric symbols |
| **Radial / hand-offs** | each peer request/reply round trip is deterministic (Fourier `RadialND`, `Sine`/`Cosine`; Mellin symbol and unifier; functional-approx method choice); a missed deadline skips an optional rung and raises `E16108` for a mandatory one; a peer SHA change invalidates exactly the dependent plans; cycle guard depth 2 |
| **PDE reductions** | the rows of 10.9 against the closed forms (Poisson kernel `z/(r**2 + z**2)**(3/2)`, Gaussian heat kernel, membrane modes, finite-Hankel disc series) |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly |
| **Async ordering / determinism** | results independent of completion order; speculative races by the fixed rule of 12.6; discrete plans bit-reproducible |
| **Incrementality** | editing one function invalidates only its HST/summary/plan/code; a rule patch invalidates only dependents; a default-convention or default-order change invalidates all keyed plans |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Backprop engine (adjoint consumer): [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)
- Rule catalog and container: [`hankel-transforms.md`](./hankel-transforms.md), [`hankel-tree-container.md`](./hankel-tree-container.md)
- TEC owner and sibling transform engines: [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) (TEC sections 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0), [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`gradient-tree-container.md`](../../calculus/grad/gradient-tree-container.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)
- Peer catalogs: [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md), [`limits.md`](../../calculus/limits/limits.md), [`series.md`](../../math/series/series.md), [`sequences.md`](../../math/sequences/sequences.md), [`residues.md`](../../calculus/residues/residues.md), [`functional-approx.md`](../../math/functional-approx/functional-approx.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`mellin-transforms.md`](../mellin-transform/mellin-transforms.md), [`laplace-transforms.md`](../laplacian/laplace-transforms.md), [`pde.md`](../../calculus/differential-equations/pde/pde.md), [`ode.md`](../../calculus/differential-equations/ode/ode.md)
- Peer shadow-tree engines and their compile phases / opcode blocks (all **PENDING CONVENTION**): derivative GST 5.5 (`0x70..0x7F`), integral 5.6 (`0x80..0x8F`), limits 5.7 (`0x90..0x9F`), series 5.8 (`0xA0..0xAF`), residues 5.9 (`0xB0..0xBF`), partial fractions 5.10 (`0xC0..0xCF`), sequences 5.11 (`0xD0..0xDF`), Fourier + inverse 5.12 (`0xE0..0xEF`), Laplace + inverse 5.13 (`0xF0..0xFF`), Z + inverse 5.14 (`0x0100..0x010F`), Mellin 5.15 (`0x0110..0x011F`), **Hankel 5.16 (`0x0120..0x012F`, this document)**, functional approximation 5.17 (`0x0130..0x013F`): [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)

## 18.6 Open items

1. **Is the core adequate for Hankel, and what in FST 3.2 needs changing?** Adequate as written for pair lookup, the property rewrite system, stamps, cost units and the hand-off protocol, and for the scalar `strip_sigma` with the **`min` combination** (the Hankel `k`-strip is centred and even; scaling gives `sigma -> alpha sigma`). **Text-level corrections to the 3.2 Hankel row** (no structural change): (a) *region* "`k > 0`, order `nu > -1/2`": validity is order-dependent and split (`Re nu > -1` for the transform and Plancherel, `nu >= -1/2` for the inversion theorem), and the **order is not a TEC slot** (extension `HanOrder`); the **r-side exponents / power window** (the Mellin-strip analogue on the signal side) also need an extension (`HanRegionExt`, `HanWindow`); (b) *space*: add `L1(r dr)`, absolute / conditional / Abel kinds, `Measure` rings and the Zemanian / radial tempered dual, and the **asymmetric weight**; (c) *adjoint*: "self-adjoint in `L2(r dr)`" holds only for the unitary conventions; in general `T^* = (A_f**2/cb**2) T^(-1) = (2 pi)**(2 ca) T^(-1)` **in the weights `r dr`, `k dk`** (checked, 17.1); (d) *discrete analogue*: the grids are non-uniform (Bessel zeros), the adjoint is an orthogonality statement with Bessel weights, plus FFTLog on a geometric grid; (e) *inversion*: "self-reciprocal (`nu` fixed)" confirmed; with the convention constants `A_i = cb**2/A_f`.
2. **Other mismatches with the core**: (f) `TecConvention (ca, cb)` is reused with a new meaning (`cb > 0` kernel scale, `A_f = cb (2 pi)**ca`, `A_f A_i = cb**2`, replacing the Fourier `ka ki = abs(cb)/(2 pi)`) and needs `HanConventionExt` for weight and radial dimension; (g) the **atom scaling table of TEC 7.2** (`delta(c w) = delta(w)/abs(c)`) is wrong for *radial* deltas (`delta(k - a)/k` scales with `c**(-2)`): a Hankel atom table is required (7.2); (h) **`TecPeer` has no value for the Fourier engine** (TEC 10.0): needed by every sibling; `15` proposed; (i) the **modulation / shift wrappers** of TEC 7.3 have no Hankel counterpart (the rewrite system and its termination argument are unchanged, with the wrappers of 7.3 here); the termination measure had to be extended by the rule "an order shift consumes a wrapper"; (j) the TEC 8.4 **mirror-integrity check** (6) does not apply (no inverse catalog); replaced by the involution checks of 8.4.
3. **Catalog defect candidates** (the five defects named here as leaf 37, row 154, rules 232, 233 and 237 were repaired in the catalog afterwards and the container was regenerated; the remaining observations are still open): leaf 37 is cut at the arrow `F_nu(k) -> 0` (only rule containing an arrow); leaves 125 and 181 are the same row; row 154 has a garbled result cell (intended `I_0(b min(a, k)) K_0(b max(a, k))`, verified); rule 233's title says `2F1` for a `1F1` formula and rule 232's title says Struve / Lommel for a `2F1` formula; **rule 237's coefficient decay `m**(-3/2)` for `f(R) = 0` is not what is measured** (`m**(-5/2)`, 7.8); rule 22-23 (`sin(a r)/r`, `cos(a r)/r`) are Abel-typed and the catalog does not say so; row 9 and rules 65-67 state the convolution with two different normalisations (`2 pi F G` for the 2-D convolution, `F~ G~` for the Hirschman one: consistent, derived in 7.5, but not cross-referenced).
4. **Request spellings** (`hankel`, `ihankel`, `qdht`, `fftlog`, `$hk`), the `HstConfig.convention` field and the attribute `@hk_rule` are not in the convention documents (**PENDING CONVENTION**); likewise the **error registry row** for `E16101..E16108`, the **opcode block** `0x0120..0x012F`, the **phase number** 5.16, the contour code for branch-cut indentation, the bank `0x0019`, the `TecPeer` value 15.
5. **Permanent id map** (`hankel-id-map.md`, `hankel-regex*.csv`) is specified (6.8) but not generated.
6. **Chapter/group routes** (5.4) and the order-tag counts are textual; the counts will move when the generator learns more idioms.
7. **Derived but not run**: the FFTLog low-ringing phase condition and the choice of `n` (7.13: only `abs(u) = 1` at `q = 0` and the Mellin line integral were run); the FFTLog adjoint at `q != 0` (10.1 rule 7); the Hankel-Clifford reduction was checked algebraically on the catalog pair, not numerically; the angular-harmonic phase for `cb_F > 0` (7.2) is derived from Jacobi-Anger, not run.
8. **Not in the catalog, used as optional engineering**: the halving rule for the Ogata step (checked on one profile only), the edge rule `k**(-mu-3/2)` (derived from the Sonine rows and checked on three of them), the dimension interpretation `n = 2 nu + 2` of the Hirschman convolution (derived), the decision thresholds of 9.2 (design targets).
9. **Index transforms** other than Hankel-Clifford (Kontorovich-Lebedev, Mehler-Fock, Weber, Meijer, modified Hankel) are bound as requests but only their stated pairs are table leaves; `K_(i tau)`, `P_(-1/2 + i tau)` and `Y_nu` evaluators are not part of this engine.
10. **Complex orders** are accepted only through the Gamma-quotient rows (no real-valued stamps); negative non-integer orders in `(-1, -1/2)` transform but have no pointwise inversion claim.
11. **Cost constants** (`c_J = 60`, `c_G = 200`, `N_O = 80`, budgets, grid limits) are design targets to be tuned by the benchmark plan; offline measured tuning is not defined.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `hankel-transforms.md`, 404 lines by the helper (403 newline-terminated), SHA-256 `9a8c8b959cadfa60ce38a272c9e54e2489bbe803c045f957f0ad3aee8bf2db4e` (identical to the container's coverage proof) |
| Container (for the automaton key) | `hankel-tree-container.md`, 563 lines, SHA-256 `972143d8e7944d67679330b7f8f17f35baf0ffe638f9c1b672644361e0c49187` |
| Catalog leaves | 330 = 158 rows + 172 rules; 6 parts, 13 chapters, 25 groups; helper anomalies 0; pipe-lines 190 = 158 rows + 18 group rows + 7 headers + 7 separators |
| Route totals (5.4) | `TBL` 56, `PDE` 32, `DIS` 27, `OPT` 23, `INT` 22, `SPF` 19, `SER` 18, `OPR` 17, `RFP` 16, `NUM` 15, `RFE` 14, `IDX` 11, `DEF` 10, `IDN` 9, `ML` 9, `ASY` 8, `KER` 7, `CNV` 6, `SRF` 4, `MEL` 2, `STA` 2, `CHK` 2, `DST` 1 (sum 330) |
| Rule leaves (by route) | 172: `DIS` 27, `OPT` 22, `PDE` 19, `NUM` 15, `OPR` 14, `RFE` 11, `IDX` 11, `DEF` 10, `SER` 9, `ML` 9, `INT` 6, `CNV` 6, `SPF` 4, `ASY` 3, `MEL` 2, `STA` 2, `SRF` 1, `DST` 1 |
| Key collisions | container keys: 329 distinct (1 shared pair: leaves 125, 181, one row stated twice); 87 pair-like rows: 82 distinct profile texts, 80 distinct transform-side texts, 7 shared transform texts (rows stated in both pair tables), 4 profile-text groups differing only by order |
| Order tags (158 rows, heuristic) | fixed `nu = 0` 35, `nu = 1` 4, `nu = 1/2` 3, `nu = 2` / `-1/2` / `3/2` 1 each; general order 36; untagged 77 |
| `RegexSet` capacity check | 110 flat-matchable patterns (87 pair-like + 16 value + 7 kernel rows) vs `max_set_patterns` 4096 -> 1 shard; 172 rule leaves structural; 27 `DIS` rules name guards |
| Permanent-id plan | bank `0x0019` (proposed), 13 blocks `0x00..0x0C`, no wide chapter |
| Parser | `regen.parse` helper (read-only import) for the catalog; route assignment (explicit ordinal lists, result-shape rule for `TBL`/`SPF`), key and order-tag scripts in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3, no third-party libraries (series / asymptotic `J_nu`, `I_nu`, Newton Bessel zeros, Simpson in `r` and `k`, Lanczos complex Gamma, Mellin-Barnes trapezoid, QDHT matrix, Ogata sum, Delsarte quadrature, Abel-damped extrapolations); results quoted in sections 7, 8, 10 and 17 |

The route classification, the order tags and the key collision counts are **heuristic text classifications**, not semantic proofs; they exist to make the automatic-versus-bound split explicit and reproducible. Regenerate this record whenever the catalog changes (the SHA-256 values are embedded above).
