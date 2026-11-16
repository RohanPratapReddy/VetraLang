# LAPLACE SHADOW TREE (`LST`) — AST-ALIGNED FORWARD / INVERSE LAPLACE-TRANSFORM TRAVERSAL, ROC-AWARE REGEX-DRIVEN PAIR MATCHING, PROPERTY-REWRITE, ODE / CONTROL SOLVING, INVERSION LADDER AND ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Laplace Shadow Tree (LST)**. It is the Laplace-transform instantiation of the Transform-Engine Core (TEC) defined once in the Fourier engine ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md), sections marked `[TEC]`: 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0) and the sibling of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST"), the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST") and the Fourier Shadow Tree ("FST"), whose section numbering (1-19) and conventions are kept. The LST is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`LstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a Laplace transform can be requested (unilateral at `0-`, `0`, `0+`; bilateral; Laplace-Carson; Laplace-Stieltjes; multidimensional; matrix resolvent; fractional; ODE / PDE / integro-differential / delay solving; transfer-function and control analysis; forward **and** inverse), **matches** each signal expression against **two root subtrees**: the **forward subtree** ([`laplace-tree-container.md`](./laplace-tree-container.md), 1042 leaves of [`laplace-transforms.md`](./laplace-transforms.md)) and the **inverse subtree** ([`inv-laplace-tree-container.md`](../inv-laplacian/inv-laplace-tree-container.md), 920 leaves of [`inv-laplace-transforms.md`](../inv-laplacian/inv-laplace-transforms.md)), using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a technique ladder (table pair, linearity, delay / shift / scaling, derivative with initial conditions, convolution / Duhamel, periodic rules, distribution typing, value-theorem guards, ODE / PDE / control solving, partial fractions, residues, Bromwich contours, branch cuts, numerical inversion with method and precision selection, sibling-transform and numeric hand-offs) and produces **transform plans** whose every result carries a **region of convergence (ROC)**, a **causality / sidedness class**, a **convention** (including the initial-value convention `0-` / `0` / `0+`), an **exactness class** and a **verification stamp**.
- **NOTE**: The engine is the **second client of the TEC**. Everything marked `[TEC]` in the FST is **referenced by section number, not restated**; this document gives only the Laplace **instantiation** of those sections (convention registry 7.2, property engine 7.3, region tracking 7.7, stamps 8.4) and the Laplace-specific layer: **ROC algebra** (7.7), **sidedness and initial-value distributions** (7.6), **value-theorem guards** (7.8), **ODE / PDE solving** (7.9), **control and stability** (7.10), **delay and periodic rules** (7.11), the **inversion ladder** (7.12-7.13), **numerical inversion with method choice and precision** (7.14) and **fractional / irrational transforms** (7.15). Section 3.2 of the FST carries the instantiation row for this engine; the points where this design needs more than that row are listed in 3.2 below and in 18.6.
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing the two catalogs with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) and in sections 7 and 10 were checked in pure Python (Simpson quadrature, RK4 integration, exact `Fraction` / 60-digit `Decimal` arithmetic for Stehfest and Gaver-Wynn-rho, fixed Talbot and Euler contours, Newton root finding for the delay equation, Durand-Kerner roots for Routh-Hurwitz); **nothing in this specification was compiled or run** beyond those checks.
- **NOTE**: The route columns of section 5.4 (`TBL`, `ROC`, `CTL`, ...) are a **chapter-level classification** of catalog entries (with *computed* marker counts), not a semantic proof (same status as the `class` column of the GST and IST). Soundness never rests on them: every closed form is stamped (section 8.4). The abbreviation `LST` always means the **shadow tree**; the Laplace-Stieltjes transform is written out (`Laplace-Stieltjes`, catalog ordinals 772-773, 782-786) and never abbreviated.

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 1230 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `38afe961fbe7...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::control`, `$std::signals`, `$std::advmath` and `$std::math`. Somewhere a **transform of a causal or two-sided signal** is requested: `laplace(f, t, s)` of a symbolic signal, `ilaplace(F, s, t)` of a symbolic s-domain expression, the solution of a linear ODE / PDE / integro-differential equation `P(d/dt) y = g` with initial conditions, a transfer function `G(s) = Y/U` with its step response, stability verdict and margins, a state-space model `C (sI - A)^(-1) B`, a delay element `e**(-s*T)`, a periodic forcing, a queueing or renewal transform, or a numerical inversion of an s-domain program that has no closed form. Evaluating that dynamically (a symbolic integrator at every use, a default numeric inverter with a fixed method) costs search time at run time, repeats symbolic work, silently drops the **region of convergence** (the same expression `1/(s + 1)` is `e**(-t) H(t)` for `Re s > -1` and `-e**(-t) H(-t)` for `Re s < -1`), mixes the **`0-` / `0+` conventions** for initial conditions (a unit jump contributes a `delta` to the derivative), applies the **final-value theorem to unstable systems** and returns numbers from a numerical inverter without a statement of method, parameters and **required working precision** (Stehfest in double precision loses about `0.6 N` digits). A **compile-time shadow tree** does the matching, convention alignment, ROC propagation, property rewriting, equation solving and inversion-method selection *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a closed form with ROC, causality and convention, a distribution with its impulsive part, or a numerical-inversion program with its method, parameters, precision and error bound.

The defining differences from the integral, derivative and Fourier engines:
1. **The ROC is part of the answer.** A Laplace result is a *pair* `(F(s), ROC)`: the half-plane `Re s > sigma_0`, the left half-plane, a strip, the whole plane, or empty. The algebra of 7.7 carries it through every property (sum and convolution intersect, shift moves, scaling scales, product adds abscissae) and refuses answers whose ROC is empty (a bilateral sum of a right-sided and a left-sided signal with disjoint half-planes has **no** transform). The Fourier transform is the specialisation `s = i*w` **only if the imaginary axis lies in the ROC** (10.8).
2. **Sidedness and the initial-value convention are first-class.** Unilateral at `0-` (the default, impulses at the origin included), unilateral at `0+` (classical derivative), and bilateral are three different operators. `L{f'} = s*F - f(0-)` uses the distributional derivative; `s*F - f(0+)` the classical one; they differ by the jump (7.6). The convention registry (7.2) plans the conversion exactly.
3. **Existence is exponential order, not integrability.** `e**(t**2)`, `e**(e**t)` and `1/t` have no Laplace transform (ordinals 733-735); a requested transform of such a signal is proved non-existent (`E16072`) with the reason, never formally evaluated.
4. **The inverse is a ladder, not a table.** Table, property, polynomial division (impulsive part), partial fractions, Heaviside residues, Bromwich closing contours, branch-cut (Hankel) contours, series, and numerical inversion with a **method choice** (Stehfest, Talbot, Euler / Abate-Whitt, de Hoog, Weeks, Zakian, Gaver-Wynn-rho) and a **precision requirement**; and the numerical inversion is **ill-posed** (Hadamard), so noisy data go to regularisation (7.12).
5. **Equations are the main client.** Linear constant-coefficient ODEs, integro-differential and delay equations, PDEs in time, circuits and transfer functions are solved *algebraically in `s`* and inverted; stability is decided from pole locations (Routh-Hurwitz exactly), and the value theorems are **guarded** (a pole in the right half-plane or on the imaginary axis forbids the final-value theorem).
6. **Forward and inverse are one engine with two root subtrees.** The inverse subtree mirrors the forward one (390 of the 413 `Inverted Catalog Pairs` leaves are verbatim role-swapped copies of forward rows, *computed*, 5.4), so inverse pair lookup is a **reverse-key** lookup in the forward perfect hash, and every plan is **stamped by the opposite direction**.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong transform, never a wrong ROC** | every closed form is stamped by round trip, defining-integral quadrature, Plancherel or exponential-test pairing before publish; ROC, causality, convention, type and exactness travel with it (7.2, 7.6, 7.7, 8.4) |
| 2 | **Convention-correct** | one convention registry (`LapConvention` over the TEC registry) with exact conversion between `0-` / `0` / `0+`, unilateral / bilateral, Laplace-Carson and moment-generating signs (7.2) |
| 3 | **Fast** | exact `O(1)` perfect-hash lookup (forward and reverse key) first; regex only for fusion / family / text patterns; cost-ordered ladder; inversion nodes and weights cached by `(method, parameter, precision)` (6, 7, 9) |
| 4 | **Honest about regions and types** | `LapRoc` with a `tight` flag on every result; `TecValueType` (function / distribution / measure / series) with the impulsive part; undefined distributional products and empty ROCs are `E16072`, never a guess (7.6, 7.7) |
| 5 | **Sound value theorems and stability** | initial / final value guards by pole location after exact cancellation; Routh-Hurwitz in exact rational arithmetic (7.8, 7.10) |
| 6 | **Numerical inversion with a contract** | method chosen from the class of `F` (branch structure, oscillation, discontinuity, analytic continuation), parameters and **working precision derived**, a second method of a different family verifies (7.14) |
| 7 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines, speculative inversion-rung races (10, 12) |
| 8 | **Exhaustive** | every transform-requesting construct class in 5.1 is handled; every one of the 32 chapters (22 forward + 10 inverse) is bound in 5.4 |
| 9 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16071..E16078`; budgets on every search loop and on numerical precision (7.1 termination guard, 7.14) |
| 10 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic seeds for sample points, no completion-order dependence, bit-reproducible inversion nodes and weights (12.6) |

## 1.3 Where the LST sits

New compile phase **5.13 "Laplace Shadow"** (**PENDING CONVENTION**: phase number from the cross-engine allocation) after the Fourier shadow (phase 5.12) and before the Z shadow (5.14), still before *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, constants, matrix shapes and ODE orders known) and runs again after monomorphization for generic functions (one LST per instantiation, like VIR). It **needs the derivative GST** (property proofs, parameter derivatives, `f'` for distributional checks), the residue, partial-fractions, limits and functional-approximation engines of section 10, and is *needed by* the GST in one direction: the **adjoint rules** of 10.1 (the gradient of a transform output is a transform of the cotangent with the exact scalings listed there).

| # | Phase (compilation-engine section 1.4) | LST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types, constants, ODE orders, matrix shapes, `$const` values, parameter ranges |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields read by a transform) |
| 5.5 | Gradient Shadow (GST) | peer: derivative and adjoint plans |
| 5.6 | Integral Shadow (IST) | peer: defining integrals, Laplace-type integral requests |
| 5.7 / 5.8 / 5.9 / 5.10 / 5.11 | Limits / Series / Residues / Partial-fractions / Sequences shadows | peers (10.3-10.6) |
| 5.12 | Fourier Shadow (FST) | sibling on the shared TEC: the imaginary-axis specialisation (10.8) |
| **5.13** | **Laplace Shadow (this spec; forward + inverse)** | **build LST, match pairs, align conventions, propagate ROC, rewrite properties, solve equations, plan inversion, verify** |
| 5.14 / 5.15 / 5.16 | Z / Mellin / Hankel shadows | siblings (10.8) |
| 5.17 | Functional-approximation tree | peer: numerical inversion rules, regularisation (10.7) |
| 6 | Decorator/macro expansion, monomorphization | re-key LST per instantiation |
| 7 | VIR construction | consumes the plan: emits `lt.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted closed forms and inversion kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `LT_*` ops (opcode block `0xF0..0xFF`, 12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    LST["Laplace Shadow Tree<br/>(SoA, same ids)"]
    FT["Forward subtree<br/>(1042 leaves, PHF)"]
    IT["Inverse subtree<br/>(920 leaves, PHF + reverse key)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    ROC["ROC algebra<br/>(strips, causality, conventions)"]
    LAD["Technique ladder<br/>(plan + cost model + inversion method choice)"]
    PEERS["Peer engines<br/>deriv GST / IST / residue / PF / limits / series / func-approx / Fourier, Z, Mellin, Hankel"]
    PLAN["LstPlan<br/>(closed form + ROC + convention + type + stamp, or inversion program)"]
    VIR["VIR lt.* / Tier-1..3 JIT"]

    SRC --> AST --> LST
    FT <--> LST
    IT <--> LST
    RX <--> LST
    ROC <--> LST
    LST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "LST" adds on top of existing pieces

| Existing piece | What it already provides | What the LST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel transform-oriented annotation tree (request kind, direction, sidedness, convention, ROC, causality) |
| Laplace Tree / Inverse Laplace Tree (containers) | rule lookup by head/shape, `LaplaceKind` (8 kinds) and `InvLaplaceKind` (6 kinds), ROC guard errors `E8165 / E8166 / E8170 / E8174`, the `LaplaceEmitter` / ODE-PDE solver and `InvLaplaceEmitter` / `TalbotBromwich` | the **traversal that asks the right question for every node**, the convention registry, the ROC algebra, the property rewrite engine, composite recognition, distribution typing, value-theorem guards, ODE/PDE/control planners, inversion-method choice with precision, cross-engine hand-offs, verification |
| Derivative GST | derivative and adjoint plans | property proofs, parameter derivatives (the Leibniz rule of ordinal 799), the **exact adjoint rules** for transform and inversion outputs |
| Integral Shadow Tree | defining integrals | the LST answers the IST's `TransformRequest` kinds 0 and 3 ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) and calls the IST for the defining integral on a table miss and for the branch-cut line integral |
| Fourier Shadow Tree (TEC owner) | convention registry, property engine, region/space tracking, stamps, hand-off protocol | the Laplace instantiation of each, plus the `s = i*w` specialisation guarded by the ROC |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **signal-pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **LST** | Laplace Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *signal-region* node |
| **TEC** | Transform-Engine Core: the convention / property / pair / composite / distribution / region / stamp layer defined in the FST and shared with the Z, Mellin, Hankel engines |
| **Request** | A node asking for a transform: direction (`Forward`/`Inverse`), kind (unilateral, bilateral, Laplace-Carson, Laplace-Stieltjes, n-D, matrix resolvent, fractional, ODE, PDE, transfer function, value-theorem query, numerical inversion, theorem), variables, convention, wish (`Symbolic`, `Numeric`, `Both`), tolerance |
| **Signal region** | The sub-DAG below a request: all nodes that depend on the transform variable (`t`, or `s` for the inverse). Only region nodes get an `LstNodeHot` record |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `V/C/L/D/E/H/...`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (delayed / damped / scaled catalog function, causal window times function, periodic extension, sum, convolution) as one catalog leaf or one property chain |
| **ROC** | Region of convergence of `F(s)`: the set of `s` for which the defining integral converges (`LapRoc`, 3.1): right half-plane `Re s > sigma_c`, left half-plane, strip, entire plane, empty. `sigma_c` is the abscissa of convergence and `sigma_a >= sigma_c` the abscissa of absolute convergence (ordinals 728-729) |
| **Sidedness** | Which signal support the operator sees: `Uni0m` (lower limit `0-`, impulses at the origin included), `Uni0` (the function convention of the table rows), `Uni0p` (`0+`), `Bilateral` (7.2) |
| **Causality class** | `RightSided` (zero before some `t0`), `LeftSided`, `TwoSided`, `FiniteDuration` (entire `F`); derived from the ROC side and the pole structure (7.7) |
| **Convention** | `LapConvention` (3.1): sidedness, label A-E, variable kind, Carson factor, wrapping a `TecConvention` for the Fourier link |
| **Property chain** | A sequence of peeled wrappers (delay, s-shift, scaling, derivative, weight, convolution, ...) applied around a table pair; a rewrite derivation with a termination measure (7.3) |
| **Pair** | A time/s-domain equation `f(t) <-> F(s), ROC` stored as a catalog row; forward lookup keys the left side, reverse lookup keys the right side |
| **Transfer function** | A rational (or rational with delay) `G(s) = N(s)/D(s)`; poles, zeros, relative degree, stability class (7.10) |
| **Result type (`TecValueType`)** | `Function`, `Distribution` (carries an impulsive part), `Measure` (Laplace-Stieltjes), `Series` (comb / infinite-pole sums) |
| **Space (`LapSpace`)** | Class of signals in which existence was shown: exponential order, absolutely convergent, weighted `L2`, measure, causal distribution, bilateral strip, formal (3.1) |
| **Technique ladder** | Fixed cost-ordered list of techniques (7.1); each rung either returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`LstPlan`)** | Execution-ready description: closed-form program or inversion program, convention, type, ROC, exactness, stamp |
| **Stamp (`TecStamp`)** | Verification evidence: `Tabulated`, `RoundTrip`, `Parseval` (Plancherel form), `Pairing`, `Quadrature` (also used for the two-method numeric check), `Symmetry`, `ProvenNone`, `Unverified` (8.4) |
| **Exactness (`LstExact`)** | `Symbolic`, `ExactRing` (exact rational / algebraic arithmetic, e.g. Routh arrays, Stehfest weights), `Float` with a stated error bound, `HighPrecision` (extended-precision numeric with a stated digit count) |
| **Inversion program** | A numerical inverse: method, parameters, nodes, weights, working precision, tolerance, error bound (7.14) |
| **Summary (`FunctionLstSummary`)** | Interprocedural abstraction of a function used as a signal or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `LST` annotation arrays, (2) `FunctionLstSummary`, (3) one `LstPlan` per request, (4) emitted code (VIR / bytecode / inversion kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: LstDir : u8 { Forward = 0, Inverse = 1 }

$enum: LstReqKind : u8 {
    None = 0, Unilateral = 1, Bilateral = 2, Carson = 3, LaplaceStieltjes = 4,     # operator variants (7.2)
    ND = 5, MatrixResolvent = 6, Fractional = 7,                                   # n-D, (sI - A)^(-1), s**alpha kernels
    Ode = 8, Pde = 9, IntegroDiff = 10, DelayEq = 11,                              # equations solved in s (7.9)
    Transfer = 12, Stability = 13,                                                 # control queries (7.10)
    ValueThm = 14,                                                                 # initial / final value / asymptotic query (7.8)
    NumInvert = 15,                                                                # numerical inversion program (7.14)
    Property = 16,                                                                 # stand-alone theorem request (Lerch, Bromwich conditions, Tauberian)
    Stochastic = 17                                                                # LST of a distribution / queue / renewal / phase-type (7.16)
}

$enum: LstNodeKind : u8 {
    Constant   = 0,   # no dependence on the transform variable: factors out (linearity)
    Signal     = 1,   # depends on t (forward) or s (inverse)
    Parameter  = 2,   # depends on a $param field / requested parameter, not on the variable
    PiecewiseF = 3,   # H(t - a), rect, ternary, floor, abs: split at breakpoints / recognised as step or window class
    Distribution = 4, # delta family, comb, derivatives of discontinuous functions
    Periodic   = 5,   # known-period signal (7.11)
    Rational   = 6,   # rational in s (inverse side) or rational transfer function
    Opaque     = 7    # foreign / unknown callee without summary: needs @lt_rule or numeric fallback
}

$enum: LstMatchSource : u8 {
    None = 0, PhfExact = 1, PhfReverse = 2, RegexFusion = 3, RegexText = 4, NamedClass = 5, Structural = 6, UserRule = 7,
    Handoff = 8,          # result came from a peer engine (residue, PF, series, sibling transform, integral)
    Numeric = 9           # inversion / quadrature program, flagged
}

$enum: LstTechnique : u8 {                       # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, Delay = 2, SShift = 3, Scale = 4, Derivative = 5, ProductConv = 6, Periodic = 7, Special = 8,
    Distribution = 9, ValueTheorem = 10, Ode = 11, Pde = 12, Transfer = 13, PartialFractions = 14, Residue = 15, BranchCut = 16,
    Sibling = 17, Integral = 18, Numeric = 19, None = 255
}

$enum: LstExact : u8 { Symbolic = 0, ExactRing = 1, Float = 2, HighPrecision = 3 }
$enum: LstWish : u8 { Symbolic = 0, Numeric = 1, Both = 2 }

$enum: LstInvMethod : u8 {                       # numerical-inversion method classes, 7.14 (rules owned by the functional-approximation tree)
    None = 0, PostWidder = 1, Stehfest = 2, Gaver = 3, GaverWynnRho = 4, Talbot = 5, TalbotDeformed = 6, Zakian = 7,
    Euler = 8, DubnerAbate = 9, DeHoog = 10, Weeks = 11, LaguerreSpectral = 12, Pade = 13, Prony = 14, Tikhonov = 15
}

$enum: LstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, Real = 16, Causal = 32, AntiCausal = 64, CompactSupport = 128,
    ExpOrder = 256, Impulsive = 512, Periodic = 1024, Delayed = 2048, Rational = 4096, FromText = 8192, Bilateral = 16384, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: LstNodeHot {
    u32 rule;            # forward or inverse tree leaf ordinal (LaplaceRuleRef.leaf_id) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # LstNodeKind
    u8  match_source;    # LstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # LstFlag bitset
    u8  technique;       # LstTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: LstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 base_node;       # catalog-function node under a property chain (the matched pair)
    u32 chain_head;      # first wrapper of the property chain (7.3)
    u16 guard_note;      # ROC / domain guard id from the tree, if any (container E8166 / E8170 sources)
    str note;            # human-readable match/ladder trace (--emit=lt-trace only)
}
```

## 3.1 `[TEC]` instantiation — Laplace convention, ROC, space, result

The TEC types of FST 3.1 (`TecSpace`, `TecValueType`, `TecStampKind`, `TecConvention`, `TecRegion`, `TecStamp`, `TecResult`, `FstStep`) are **reused unchanged** except where the Laplace meaning differs; the differences are carried by three Laplace types that wrap or extend them (reconciliation points listed in 3.2).

```vetra
$enum: LapSided : u8 { Uni0m = 0, Uni0 = 1, Uni0p = 2, Bilateral = 3 }       # lower limit 0-, 0 (function convention), 0+, -inf
$enum: LapLabel : u8 { A = 0, B = 1, C = 2, D = 3, E = 4 }                    # catalog / registry labels, 7.2
$enum: LapVarKind : u8 { S = 0, P = 1 }                                        # s (catalog) or p (operational calculus, ordinals 918-919): the same variable, a spelling

$struct: LapConvention {
    TecConvention tec;      # the FOURIER-LINK convention: kernel e**(-s*t) on s = i*w is convention A (ca = 1, cb = -1, angular); see 7.2
    u8  sided;              # LapSided
    u8  label;              # LapLabel
    u8  var_kind;           # LapVarKind
    u8  carson;             # 1: Laplace-Carson factor s is applied (label E)
    i8  sign;               # kernel sign: -1 e**(-s*t) (default), +1 e**(+s*t) (moment-generating, label D)
}

$enum: LapSpace : u8 {                           # 16..22: engine range of TecSpace (PENDING CONVENTION: TEC needs per-engine reserved ranges)
    Unknown = 0, ExpOrder = 16, AbsConv = 17, L2Weighted = 18, Measure = 19, CausalDist = 20, BilateralStrip = 21, Formal = 22
}

$enum: LapRocKind : u8 { Empty = 0, RightHalf = 1, LeftHalf = 2, Strip = 3, Entire = 4, Unknown = 5 }

$struct: LapRoc {          # replaces the Fourier use of TecRegion.lo/hi: the intervals are intervals of Re(s)
    u8  kind;              # LapRocKind
    f64 sigma_lo; f64 sigma_hi;      # Re(s) in (sigma_lo, sigma_hi); -inf / +inf at open ends
    u8  open_lo; u8 open_hi;         # strictness of each end (Re s > sigma versus Re s >= sigma)
    f64 sigma_a;                     # abscissa of absolute convergence (>= sigma_c); equal to sigma_lo for non-negative f (Landau-Pringsheim, ordinals 730-731)
    u8  tight;                       # 1: the ROC is PROVEN maximal (rational / meromorphic closed forms: boundary at the rightmost pole); 0: only a sufficient region
    u8  side;                        # 0 right-sided, 1 left-sided, 2 two-sided, 3 finite duration (entire)
    u32 singular_set;                # handle: poles / branch points / essential singularities of F (location, order), sorted
}

$struct: LstResult {       # TecResult with the Laplace fields; `region` of the embedded TecResult is derived from `roc` (strip_sigma, below)
    TecResult tec;                   # expr, conv (fourier-link view), value_type, space (LapSpace code), region, singular_set (impulsive part), exact, err, stamp, trail
    LapConvention lconv;             # the actual Laplace convention of `expr`
    LapRoc roc;
    u32 impulsive;                   # handle: impulsive part sum c_k * delta^(k)(t - a_k), a_k >= 0 (inverse results; forward results of distributions), or 0
    u8  causality;                   # 0 right-sided, 1 left-sided, 2 two-sided, 3 finite duration
    f64 t0;                          # support start (delay) of a right-sided signal (0 when none)
    u8  conditional;                 # 1: ROC is conditional (sigma_c < sigma_a), absolute convergence only for Re s > sigma_a
    u8  value_guard;                 # bit0 initial-value theorem valid, bit1 final-value theorem valid (7.8), bit2 stable (all poles in the open LHP)
}
```

`TecRegion.strip_sigma` is **instantiated** for Laplace as the analyticity half-width *around the imaginary axis*: `min(-sigma_lo, sigma_hi)` when the axis lies in the ROC (so that `B{f}(i*w) = F{f}(w)` is legal, and the FST receives exactly the strip of FST 7.7), else `0`. The residual fields of `TecRegion` (`lo/hi` frequency intervals) are filled with the **imaginary-axis intersection** `{w : i*w in ROC}` when it is non-empty, and left empty otherwise. `support_lo` / `support_hi` carry the time-support hull (`t0` and `+inf` for right-sided signals).

```vetra
$struct: LstStep { FstStep base; u8 roc_op; }          # ladder trail step plus the ROC operation applied (intersect / shift / scale / reflect / minkowski / none)

$struct: InvPlanInfo {              # attached to NumInvert results (7.14)
    u8  method;            # LstInvMethod
    u16 n_param;           # N (Stehfest), M (Talbot, Gaver-Wynn-rho, de Hoog), n + m (Euler), terms (Weeks)
    f64 c;                 # Bromwich abscissa / shift parameter, c > sigma_a (7.14)
    u16 digits_work;       # working precision in decimal digits (derived, 7.14)
    u16 digits_target;     # requested accuracy in decimal digits
    u8  complex_nodes;     # 1: F is evaluated at complex nodes (analytic continuation certified, 7.14)
    u32 n_eval;            # evaluations of F per time point (Euler 27, Talbot M, Stehfest N, GWR 2M)
    f64 err_bound; u8 err_is_rigorous;
    u8  two_method_ok;     # 1: a second method of a different family agrees within tol (stamp)
}

$struct: LstPlan {
    u64 plan_hash;                  # content hash of (def, request, wish, tol, convention, rules_sha_fwd, rules_sha_inv, O-level)
    u8  dir;                        # LstDir
    u8  req_kind;                   # LstReqKind
    u32 n_results;
    $arr[LstResult] results;        # post-order; the last one answers the request
    $arr[InvPlanInfo] inv;          # one per numerical-inversion sub-request
    u64 cost_estimate;              # model units (9.2, 9.4)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: FunctionLstSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  signal_class;               # if the function is used as a signal: class tag (6.3)
    u8  recursive;                  # participates in an SCC
    u8  lti;                        # 1: function is a linear time-invariant system with a rational / delay transfer function (7.10)
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST, IST and FST: all LST arrays are *parallel arrays over region-dense indices*. The build step assigns each signal-region node a dense index (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region), so memory scales with the sum of signal sizes, not with the AST. `LstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `LstResult` records are sparse (one per request plus one per reduced sub-request).

## 3.2 `[TEC]` Instantiation row of this engine and the points where it needs more

FST 3.2 gives the row *kernel `e**(-s*t)` on `t >= 0`; region: half-plane `Re s > sigma_0`; space: exponential order; inversion: Bromwich contour; adjoint: transposed kernel, `1/(2*pi*i)` absorbed; discrete analogue: Z transform*. This engine instantiates it as follows and **requests four reconciliations** (also in 18.6):

| FST 3.2 slot | This engine | Difference from the row |
| :--- | :--- | :--- |
| Kernel | `e**(-s*t)` on `t >= 0` (unilateral, `0-` default) **and** on `t in R` (bilateral, label B) | the row lists only the unilateral kernel; the bilateral operator is the catalog's `B{.}` (ordinals 81, 727, 754-759) |
| Region | `LapRoc` with `Re s` interval: half-plane (right-sided), **left half-plane**, **strip** (two-sided), entire (finite duration), empty | row says "half-plane": the strip / left / entire / empty cases are needed by the bilateral kernel and by compact signals |
| Space set | `LapSpace` 16..22 (exponential order, absolutely convergent, weighted `L2`, measure, causal distribution, bilateral strip, formal) | `TecSpace` (values 0..9) has no exponential-order member; engines need **reserved per-engine ranges** (or a generic `u8 ext`) |
| Convention | `LapConvention` wraps `TecConvention`: the Fourier link is convention A (`ca = 1`, `cb = -1`), the Laplace-specific fields (sidedness `0-`/`0`/`0+`, Carson factor, kernel sign, variable spelling) sit outside | `TecConvention` (ca, cb, freq, label, dft_norm) has **no sidedness / initial-value slot**: needed by the derivative rule `s*F - f(0-)` versus `s*F - f(0+)` |
| Inversion | Bromwich contour **plus the ladder** table / property / division / partial fractions / residues / branch cut / numerical (7.12-7.14) | row names only the Bromwich contour; the closed ladder is the engine's |
| Adjoint | explicit rules per operator (10.1): sampled kernel `conj`-transposed, Bromwich-line operator `2*pi*e**(-c*t) F^(-1)`, inversion methods as weighted sums of samples | consistent with the row; the factor `1/(2*pi*i)` is absorbed by `ds = i*dw` exactly as stated in 10.1 rule 2 |
| Discrete analogue | Z transform via `z = e**(s*T)` (sampled data, ordinals 769-770, 1015-1019) and the **Fourier-series inversion family** (Dubner-Abate, Euler, de Hoog: DTFT of samples on `Re s = c`) | consistent with the row |

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; assign `node_kind` relative to each request's variable set; `height`; hash-cons id; canonicalize | per function | LST skeleton, `ExprDag` view |
| B | **Match** | For each signal-region node: forward PHF (or **reverse** PHF for inverse requests) -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **ROC** | Existence space, **ROC** (abscissae from exponential-order proofs and pole sets), sidedness / causality, singular set, support start, impulsive part, convention of each matched row, `Real` symmetry, value-theorem guards | per request (interval arithmetic + peer limit and pole queries) | `LapRoc`, `LapSpace`, flags |
| D | **Plan** | Technique ladder with cost model and budgets (7, 9): convention alignment, property chains, distribution typing, ODE / PDE / control solving, inversion method choice, reduced sub-requests, hand-offs | per request (tasks) | `LstPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): round trip through the opposite direction, defining-integral quadrature, Plancherel, exponential-test pairing, two-method numeric agreement | per result | stamped `LstResult`s |
| F | **Emit** | Instantiate rule programs through `LaplaceEmitter` / `InvLaplaceEmitter` / `TalbotBromwich` (container API) and inversion planners into VIR / bytecode / kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` closed form unless `LstConfig.tec.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

## 4.2 Stage A — iterative post-order traversal

The traversal, hash-consing, SSA renaming and variable-set rules are those of FST 4.2 (no recursion, `O(nodes)`, `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`). Laplace-specific points:

- **Canonicalization before hashing** (so the PHF key matches the containers' key32, the FNV-1a of the whitespace-free catalog expression, *checked*: `fnv1a("sin(w*t)/t") = 5c920f26` is the stored key of leaf 50 of the forward container): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `delta(c*t) -> delta(t)/abs(c)` (c constant, nonzero), `H(c*t)` -> `H(t)` for `c > 0` (`H(-t)` for `c < 0`), `H(t - a)` kept as the **step-window head** (the delay trigger), `rect((t - T/2)/T)` kept as a call head and rewritten to `H(t) - H(t - T)` only when the rect row does not apply, `abs(t)` kept (bilateral rows), `t**n/n!` and `t**p` split by integer / non-integer exponent, associative-commutative operands sorted by hash-cons id. Catalog and program text pass through the same canonicalizer, so `exp(-a*t)` and `e**(-a*t)` are one key.
- **Variable sets**: a request names its transform variable `t` and the output variable `s` (a **fresh bound variable**; SSA renames it, so it cannot be captured). A node is `Signal` if it depends on `t`; `Parameter` if it depends only on other varying symbols (a `$param` field, `a`, `T`, `w`); `Constant` otherwise. For an **inverse** request the roles swap: `s` is the variable and `t` the fresh output; for an ODE request the unknown function is the variable carrier.
- **Initial-condition annotation**: an ODE request records every initial condition with its **side** (`y(0-)`, `y(0)`, `y(0+)`); an unannotated condition `y(0) = c` is read as `0-` under the default convention and flagged `Uni0` (7.2, 7.6).

## 4.3 Statements and assignments

| Source form | LST handling |
| :--- | :--- |
| `F <- laplace(f, t, s);`, `X = ...;`, `e -> X;`, chained `a <- b <- e;` | one definition `F#k := request`; the plan result is bound to `F#k`; later uses of `F#k` as an s-domain constant are `Constant` |
| `(Ya, Yb) <-- (ilaplace(A, s, t), ilaplace(B, s, t))`, `-->` | arity-checked parallel definitions; independent tasks sharing CSE and one pole analysis when denominators agree (batch plan) |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `S += ilaplace(...)`, `++ / --` | desugared to `S#k+1 := S#k op request` |
| `+++` cumulative sum | a cumulative sum of samples is the transform of a staircase (`1/(1 - e**(-s*T))` factor, ordinal 817); `Discrete` samples are handed to the Z engine (10.8) |
| assignment into a place (`A[i] <- ilaplace(row)`) | request hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time (closed form, or exact rational inversion for rational `F`) when its inputs are constants; the value is folded |
| `y <- $solve_ode(eq, ic)` (**PENDING CONVENTION** spelling, also `$eval("ode ...")`) | an `Ode` request: transform, solve algebraically, invert (7.9) |

## 4.4 Control flow

| Construct | LST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside a signal** | `PiecewiseF`: pieces are matched against the step-window class `Hs` (`H(t - a)`, `rect`, indicator of an interval) first; otherwise the planner splits at the predicate boundary (solve-engine hand-off), transforms each piece **as a delayed window** (`f_k(t) (H(t - a_k) - H(t - a_{k+1}))` is `e**(-a_k s) L{f_k(t + a_k)} - e**(-a_{k+1} s) L{f_k(t + a_{k+1})}` by the non-causal shift rule, ordinal 788) and sums by linearity; finite pieces give an entire transform |
| `$if` **around** a request | the request is planned once per branch; both plans are cached; the runtime picks one |
| `$switch` / `$match` on the signal | arm-wise split as for `$if`; arms with unreachable guards are dropped |
| `$loop`, `$for`, `$while`, for-each containing a request | **loop-invariant signal** (hash-cons id independent of the loop variable and loop-carried state): hoisted and planned once; **loop-variant** signal with the loop variable as a parameter: planned once as a *parametric* request `F(s; p)`, closed form in `p` if one exists (`laplace(exp(-k*t), t)` per `k` is `1/(s + k)`), else a **batched** transform over the parameter vector; loop-carried: per-iteration plan only. A `$for` that accumulates `x_n*e**(-n*s*T)` is the Z-link (`X(z)` at `z = e**(s*T)`, ordinal 769) |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan |
| `$yld` generators | a request inside a generator is planned once; each resume re-evaluates with new data (streaming numerical-inversion time points share one set of nodes) |
| `$try / $catch / $finally`, `$defer` | `LstError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; a chain `transform -> multiply by G(s) -> inverse` is recognised as one **LTI operator** (11.1); no transform crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is a signal:
1. *Intrinsic / library signal* with a catalog leaf (`exp`, `sin`, `cos`, `sinh`, `cosh`, `sqrt`, `ln`, `erf`, `erfc`, `J0`, `I0`, `Gamma`, `H`, `delta`, `comb`, `rect`, `E_alpha` (Mittag-Leffler), window constructors) -> matched by section 6 (`PhfExact`, `PhfReverse` or `NamedClass`).
2. *User function used as a signal* `laplace(f, t)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget`, else summarized (`FunctionLstSummary`): a body with control flow becomes a `PiecewiseF` signal, a body with loops / mutation / foreign calls becomes `Opaque`.
3. *Recursive function (SCC)* -> no finite expression: `Numeric` request with the call as the kernel (Gauss-Laguerre / quadrature, 7.17); summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@lt_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the numeric ladder (7.17) flagged `Numeric`, else error `E16071`.

**Classes (`$cls`).** `$param[...]` fields read by a signal are **`Parameter`** nodes: a request depending on them is planned as a parametric request, so the class summary records `d transform / d field` availability (10.1). Typical classes: an LTI system (impulse response `h(t; params)` or transfer function `G(s; params)`), a plant with a delay, a controller (PID, lead, lag), an RLC circuit, a queue or renewal model (service-time LST), a heat / wave solver in time, a state-space sequence model. Each `$mtd` gets its own LST/summary keyed by `(impl, method, instantiation)`. A `ClassLstSummary` unions the requests of all methods and records the **pole set, relative degree and stability class** of an LTI class (11.1). Virtual dispatch uses the concrete summary when devirtualized; otherwise the call site uses the conservative union and plans each override separately. Non-parametric fields are `Constant`.

## 4.6 Equations and implicit constructs

| Construct | LST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Linear constant-coefficient ODE `P(d/dt) y = g`, initial conditions | transform with the derivative rules and `0-` conditions, solve `Y(s) = (g-part + IC-part)/P(s)`, invert by the ladder (7.9); resonance and beats are table cases | F:P08.C01 (39 worked families), F:P01.C01 ordinals 5-7, F:P03.C01 |
| Systems `x' = A x + B u`, `y = C x + D u` | `X = (sI - A)^(-1)(x(0) + B U)`; resolvent by Faddeev-LeVerrier (exact) or spectral decomposition; transfer matrix `C (sI - A)^(-1) B + D` | F:P02.C01 ordinals 83-84, F:P09.C01 ordinals 923-926 |
| Integro-differential, Volterra convolution equations `y = f + k * y` | convolution theorem: `Y = F/(1 - K)`; Abel equation `integral(0..t) f(tau)/(t - tau)**alpha dtau = g` solved by `F = G s**(1 - alpha)/Gamma(1 - alpha)` | F:P02.C01 ordinal 89, F:P08.C01 |
| Delay differential equation `y' = -b y(t - a) + ...` | `e**(-a*s)` factors; characteristic quasi-polynomial `s + b e**(-a*s)`; method of steps for the time domain; stability from the rightmost root (7.11) | F:P07.C02 ordinals 813-815 |
| PDE in time (heat, wave, advection-diffusion on a half line) | transform in `t`, solve the ODE in `x` with the boundary data, invert; kernels `e**(-x*sqrt(s/k))` (branch cut, 7.15) | F:P02.C01 ordinals 90-91, F:P08.C02 (21 rows), I:P03.C01 |
| Fractional ODE (Caputo / Riemann-Liouville) | `s**alpha Y - sum s**(alpha-1-k) y^(k)(0)`; inverse by Mittag-Leffler rows | F:P02.C01 ordinals 85-87, F:P07.C02 ordinals 809-812, I:P06.C02 ordinal 880 |
| Convolution `conv(h, x)`, Duhamel `d/dt integral f(t - u) g(u) du` | **product in the s-domain**; the convolution evaluates in closed form when the product is a table row (ordinals 12, 111, 800-802) | F:P01.C01 ordinal 12, F:P07.C02 |
| Circuits (R, L with `i(0-)`, C with `v(0-)`, mutual inductance, ideal transformer) | element equations with initial-condition sources; impedance `R`, `s L`, `1/(s C)`; mesh / node analysis as rational algebra in `s` | F:P09.C02 (29 rows) |
| Moment generating function, Laplace-Stieltjes, queues, renewal, phase-type | `E[e**(-s X)]` algebra: product for independent sums, composition for random sums, busy-period fixed point | F:P07.C01 ordinals 782-786, F:P09.C03 (24 rules) |
| Abelian / Tauberian asymptotics, Watson's lemma | asymptotic expansions only; never a closed form from an asymptotic (7.8, 7.16) | F:P10.C01 (31 rules) |
| Inverse problems: deconvolution of Laplace data, relaxation-spectrum recovery, exponential-sum fitting | **ill-posed** (Hadamard): recognised, planned as regularised numerics (Tikhonov, truncated SVD, maximum entropy), never closed-formed by guess (7.12) | I:P06.C02 (26 rules) |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the LST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to a transform variable | the variable `t` (or `s`) | `Signal` | none (class `V`) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | linearity split; **ROC intersection** | `Signal` | `Linearity` (ordinals 0, 104) |
| `a * b` | constant-factor extraction; **s-shift** (`exp(a*t)`), hyperbolic / trig modulation, **delay window** (`H(t - a)`), `t**n` weighting, general product (complex convolution) | `Signal` | ordinals 3, 8, 9, 13, 105, 109, 789-792 |
| `a / b` | rational signals, `f(t)/t` (s-integration), `f(t)/t**n` | `Signal` | ordinals 11, 110, 797-798 |
| `a ** b` | powers `t**n`, `t**p` (Gamma rows), `abs(t)`, Gaussians via `exp` | `Signal` | table rows, ordinals 801, 822 |
| `f(a*t + b)` | **affine argument**: scale (`a > 0` for unilateral), delay (`b < 0`), advance (non-causal shift), reversal (bilateral only) | `Signal` | ordinals 2, 4, 787, 788 |
| `diff(f, t, n)`, `f'` | derivative with initial conditions (side-aware), jump terms | `Signal` | ordinals 5-7, 793-795 |
| `integrate(f, tau, 0, t)` (running integral) | division by `s`; repeated integration | `Signal` | ordinals 10, 796 |
| `integrate(f(u)*g(t-u), u, 0, t)`, `conv(f, g)` | convolution theorem; Duhamel | `Signal` | ordinals 12, 111, 800-802 |
| `delta(...)`, `H(...)`, `comb`, `sign`, derivative of a discontinuous signal | distribution atoms | `Distribution` | ordinals 795, 817-821 |
| `abs`, `max`, `min`, `floor`, `frac`, ternary, `rect`, `$match` | piecewise / window / sawtooth / staircase | `PiecewiseF` | section 4.4, ordinals 805-808 |
| `x[n]`, `sum(...)` over an index with `exp(-n*s*T)` | sampled signal: Z-link, comb | `Periodic` | ordinals 769-770, 1015 |
| `matrix_exp(A*t)`, `inv(s*I - A)` | resolvent / matrix exponential | `Signal` (matrix-valued) | ordinals 83-84, 923-926 |
| `laplace(...)`, `ilaplace(...)`, `bilaplace(...)`, `$eval("laplace ...")`, catalog `L{...}` / `L**(-1){...}` text | **a request** | request | 6.6, 6.7 |
| `lti(...)`, `tf(num, den)`, `ss(A, B, C, D)`, `step(sys)`, `impulse(sys)`, `stable(sys)` | transfer-function / control requests | request | 6.7, 7.10 |
| `(a, b, c)` tuple, vector field | componentwise | `Signal` | structural |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the LST adds no statement kinds, it only recognizes **where a request sits**, what it depends on, and which statement sequences are **LTI operators** (11.1). `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.13) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Custom activation expressions given as strings | regex lexer path; P04 named leaves by registry name |
| Sampled data (arrays of `F(s_k)` or of `f(t_k)`) | `NumInvert` or `Numeric` request: the samples are the program; method planned from their layout (7.14) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the LST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of both catalogs and both containers

*Computed* from [`laplace-transforms.md`](./laplace-transforms.md) (SHA-256 `38afe961...`, 1042 leaves = 778 rows + 264 rules, 22 chapters, 10 parts) and [`inv-laplace-transforms.md`](../inv-laplacian/inv-laplace-transforms.md) (SHA-256 `0294b6d0...`, 920 leaves = 747 rows + 173 rules, 10 chapters, 7 parts): **1962 leaves, 32 chapters**. Leaf ordinals are the containers' (`laplace-tree-container.md` 0..1041, `inv-laplace-tree-container.md` 0..919). **Ordinal convention for the whole document:** a bare ordinal is a **forward** container ordinal, except inside sections 7.12-7.15 (the inversion sections), where a bare ordinal is an **inverse** container ordinal; the prefixes `F` and `I` override (`I495` is always the inverse leaf `Necessary Conditions On F`, `F495` the forward leaf 495).

**Route legend** (how the LST reaches the leaves of a chapter):

| route | meaning | reached by |
| :-: | :--- | :--- |
| `PRP` | property / theorem / convention rules (rule leaves) | rewrite engine 7.3 (`Structural`), guards 7.7-7.8, convention registry 7.2 |
| `TBL` | pair rows (constants, impulses, powers, exponentials, logarithms, trigonometric, hyperbolic, special-function, rational / delay / branch-cut families) | forward PHF + regex fusion (`PhfExact`, `RegexFusion`); reverse PHF for the inverse side |
| `NAM` | Sentinel activation library (`named`) | `lookup_name`; tag-driven entry (below) |
| `MIR` | **inverted catalog pairs**: role-swapped copies of forward rows | reverse PHF of the forward tree (6.9); *not* stored twice in the matcher |
| `ROC` | definitions, convergence, analyticity, uniqueness, value theorems, bilateral strips, transform links, completely monotone / Bernstein / Stieltjes, probability facts | **guards and space facts** (7.7, 7.8), never rewrites; sibling links to 10.8 |
| `ODE` / `PDE` | worked families for ODE / integro-differential / delay equations and for PDEs in time | equation planners 7.9 |
| `CTL` | transfer functions, stability, Routh-Hurwitz, Nyquist, Bode, PID, state-space (controllability, Riccati) | control planner 7.10 |
| `CIR` | circuit elements and common filters | 4.6 and 7.10 |
| `STO` | stochastic systems, queues, renewal, phase-type | 7.16 |
| `TAU` | Abelian / Tauberian theorems, Watson's lemma, numerical aspects of the forward transform, discrete maps (ZOH, Tustin), Prony / moment matching | 7.8, 7.16, 7.17, 10.8 |
| `BRG` | machine-learning and signal-processing bridges (state-space sequence models, HiPPO, EMA, Laplace features) and disambiguation entries | binding table 6.7 or explicit `@lt_rule`; never guessed |
| `CTR` | Bromwich conditions, contour deformation, residues, Heaviside expansion, branch-cut and series inversion | inversion ladder 7.12-7.13, 7.15 |
| `NUM` | numerical inversion algorithms, parameters, error behaviour | 7.14 |
| `ILL` | inverse problems, regularisation, completely monotone recognition | 7.12 (rung 9), 7.14 |
| `REC` | residue recipes, distributional inverses, variable substitutions, Paley-Wiener | 7.12-7.13 |

| branch | chapter | leaves | rule | row | route |
|:---|:---|---:|---:|---:|:-:|
| F:P01.C01 | Core Laplace Rules | 18 | 18 | 0 | `PRP` |
| F:P01.C02 | Laplace Transforms Table | 59 | 0 | 59 | `TBL` |
| F:P01.C03 | Higher-order patterns (nth derivative / nth power) | 4 | 0 | 4 | `TBL` |
| F:P02.C01 | Advanced Laplace Rules | 11 | 11 | 0 | `PRP` |
| F:P02.C02 | Activation, Loss, Probability, Special, and Matrix Laplace Pairs | 12 | 0 | 12 | `TBL` |
| F:P03.C01 | Core Laplace Calculator Rules | 8 | 8 | 0 | `PRP` |
| F:P03.C02 | Additional Calculator Pairs | 10 | 0 | 10 | `TBL` |
| F:P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid | 87 | 0 | 87 | `NAM` |
| F:P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareBased | 63 | 0 | 63 | `NAM` |
| F:P04.C03 | Activations: Adaptive: complex, EIS, fractional, locally-adaptive, ... | 74 | 0 | 74 | `NAM` |
| F:P04.C04 | Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / SquareRoot / ... | 94 | 0 | 94 | `NAM` |
| F:P05.C01 | Advanced Domain Laplace Transforms | 10 | 0 | 10 | `TBL` |
| F:P06.C01 | Extended Laplace Pair Table | 276 | 0 | 276 | `TBL` |
| F:P07.C01 | Definitions, Convergence, and Analyticity | 61 | 61 | 0 | `ROC` |
| F:P07.C02 | Properties And Operational Rules (Extended) | 40 | 40 | 0 | `PRP` |
| F:P08.C01 | Worked Families For Ordinary And Integro-Differential Equations | 39 | 0 | 39 | `ODE` |
| F:P08.C02 | Worked Families For Partial Differential Equations (Laplace In Time) | 21 | 0 | 21 | `PDE` |
| F:P09.C01 | Transfer Functions, Stability, And Control Rules | 51 | 51 | 0 | `CTL` |
| F:P09.C02 | Laplace Circuit Analysis And Common Filters | 29 | 0 | 29 | `CIR` |
| F:P09.C03 | Stochastic Systems, Queues, Renewal, And Phase-Type Transforms | 24 | 24 | 0 | `STO` |
| F:P10.C01 | Abelian And Tauberian Theorems, Asymptotics, And Numerical Aspects | 31 | 31 | 0 | `TAU` |
| F:P10.C02 | Machine Learning And Signal Processing Bridges | 20 | 20 | 0 | `BRG` |
| I:P01.C01 | Core Inverse Laplace Rules | 18 | 18 | 0 | `PRP` |
| I:P01.C02 | Inverse Laplace Transforms Table | 48 | 0 | 48 | `TBL` |
| I:P02.C01 | Advanced Inverse Laplace & Numerical Bromwich Rules | 6 | 6 | 0 | `PRP` |
| I:P02.C02 | Inverted Catalog Pairs (all F(s) -> f(t) from laplace-transforms.md) | 413 | 0 | 413 | `MIR` |
| I:P03.C01 | Domain-Specific Inverse Laplace Table | 6 | 0 | 6 | `TBL` |
| I:P04.C01 | Bromwich Integral Conditions And Contour Deformation | 52 | 52 | 0 | `CTR` |
| I:P05.C01 | Extended Inverse Laplace Pair Table | 280 | 0 | 280 | `TBL` |
| I:P06.C01 | Numerical Inversion Algorithms, Parameters, and Error Behaviour | 38 | 38 | 0 | `NUM` |
| I:P06.C02 | Inverse Problems, Regularisation, And Completely Monotone Recognition | 26 | 26 | 0 | `ILL` |
| I:P07.C01 | Residue Recipes, Distributional Inverses, And Variable Substitutions | 33 | 33 | 0 | `REC` |
| **total** | 32 chapters (22 forward + 10 inverse) | **1962** | **437** | **1525** | |

**Route totals** (*computed*): forward subtree (1042): `TBL` 371, `NAM` 318, `PRP` 77, `ROC` 61, `CTL` 51, `ODE` 39, `TAU` 31, `CIR` 29, `STO` 24, `PDE` 21, `BRG` 20. Inverse subtree (920): `MIR` 413, `TBL` 334, `CTR` 52, `NUM` 38, `REC` 33, `ILL` 26, `PRP` 24. Both: `TBL` 705, `MIR` 413, `NAM` 318, `PRP` 101, `ROC` 61, `CTR` 52, `CTL` 51, `ODE` 39, `NUM` 38, `REC` 33, `TAU` 31, `CIR` 29, `ILL` 26, `STO` 24, `PDE` 21, `BRG` 20 (sum 1962).

**Rule leaves** (437 = 264 forward + 173 inverse), sub-classified by text (*computed*, heuristic): **transform-operator rewrite rules** (the expression or result cell contains `L{...}`, `B{...}` or `L**(-1){...}` within the property chapters F:P01.C01, F:P02.C01, F:P03.C01, F:P07.C02, I:P01.C01, I:P02.C01, I:P07.C01) 61 forward + 32 inverse = 93, the rewrite system of 7.3; **value-theorem and existence statements** (ordinals 15-17, 732-753) become guards (7.7-7.8); **control rules** (F:P09.C01, 51) the planner 7.10; **probability / queue rules** (F:P09.C03, 24 plus ordinals 782-786) 7.16; **numerical-inversion rules** (I:P06.C01, 38, plus I:P02.C01 ordinals 69-71) the method table 7.14; **contour / residue rules** (I:P04.C01, 52) the ladder 7.12-7.13. Only the 61 + 32 operator rules are **rewrites**; every other rule leaf is a **guard, a planner table or a recognition fact**, never a rewrite (the same status as the FST's theorem-like rules).

**ROC annotation of the forward rows** (*computed*, text markers): of 778 rows, 563 carry a half-plane `Re(s) > ...`, 88 a strip (`... < Re(s) < ...` or a bilateral strip note), 21 `all s`, and **106 carry no ROC text** (39 ODE + 20 PDE + 29 circuit worked families, 7 in `P05.C01`, 5 in `P03.C02`, 4 in `P01.C03`, 1 + 1 elsewhere); for those the ROC is **derived by the ROC engine** (7.7) from the pole / branch set, not tabulated. The 318 activation rows all carry a ROC (231 half-plane, 87 with a bilateral strip note). Of the 747 inverse rows, 580 carry a half-plane, 89 a strip, 21 `all s`, 1 a left half-plane and 56 none (the ROC of the `F(s)` side).

**The 318 forward activation leaves (`NAM`) carry a result tag** (*computed*, tag = text of the result column): 110 `causal Laplace` via special-function reduction (geometric series in `e**(-x)`, digamma / polygamma / Hurwitz zeta in `s`), 85 `causal Laplace L{f(t)*H(t)}(s) = integral(0..inf) f(t) e**(-s*t) dt` (**definition only**: the numerical route of 7.17, Gauss-Laguerre / quadrature with the ROC from the growth of the activation), 50 `causal piecewise-polynomial Laplace` (`sum e**(-s*t_k)*(c0/s + c1/s**2 + ...)`: **exact**, the delay rule per breakpoint), 47 `erfc / exponential-shifted rational or Gaussian-erfc` transforms, 13 `rational s/(s**2+w**2) and w/(s**2+w**2) terms`, 7 `finite rational polynomial in 1/s`, 6 `fractional-order Laplace s**alpha * f_base(s) - initial...`. The tag selects the ladder entry point (exact piecewise delay sum, special-function table, quadrature) and is **advisory**: the verified result decides.

**Inverted-pair mirror** (*computed*): of the 413 leaves of `I:P02.C02`, **390 are verbatim role-swapped copies of forward rows** (307 from the four activation chapters, 48 from `F:P01.C02`, 12 from `F:P02.C02`, 10 from `F:P05.C01`, 9 from `F:P03.C02`, 4 from `F:P01.C03`). The remaining 23 do not match a forward row verbatim: **10 are truncated at an unescaped `|`** (the forward ROC `Re(s) > |a|` is stored as `Re(s) >`: ordinals 107-110, 118-121, 130, 154 of the inverse subtree: `sinh`, `cosh`, damped `sinh` / `cosh`, `J_0`, `J_n`, `I_0`, `I_n`, Mittag-Leffler, `sinh(a t)/t`), **11 differ only by the escaped-pipe spelling of activation names** (`|x|` written `\|x\|`), 1 is the bilateral `e**(-a*|t|)` row (escaped-pipe spelling) and 1 has an **empty cell** (ordinal 113: the forward `abs(t)` row, written `|t| (causal = t)` with unescaped bars, loses its signal cell in the mirror). The LST treats the 10 truncated rows as **catalog defects repaired from the forward row** (the mirror is regenerated, never matched from the damaged text) and lists them in the generation record (19); it never builds a pattern from a truncated cell.

**Duplicate keys** (*computed*, key = FNV-1a of the whitespace-free expression, the container definition): forward 1036 distinct keys over 1042 leaves (6 keys shared by 2 leaves), inverse 912 distinct over 920 (7 shared keys, 8 extra leaves). The LST resolves duplicates by branch scope and by the leaf's convention label, and requires equal results when both leaves fire (a divergence is a catalog defect reported at build time, not a runtime choice).

---

# 6. THE MATCHING ENGINE (LAPLACE TREES + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` | `O(1)` | no match needed (constant: factored by linearity) |
| 2 | **Forward PHF** on canonical key32 (container sections 7-11), then canonical-hash verification (constants `a, b, T, w, n, p` bound as *parameters* of the leaf, not compared by value); **for an inverse request, the native inverse PHF and then the reverse index** (6.9) | `O(1)`, <= 2 probes | `PhfExact` / `PhfReverse` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (affine argument, equality marker, delay window, real rate, step-window class) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference -> `lookup_name` (activation registry, 318 `named` leaves) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, constant multiple, product, composition with affine argument, derivative, convolution, periodization, comb) | `O(1)` | `Structural` |
| 6 | `@lt_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (rational -> partial fractions / residue; Fourier-shaped -> FST; sequence-shaped -> Z; power-law -> Mellin; radial / Bessel -> Hankel; series-friendly -> series; Laplace-type integral -> IST) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.14, 7.17) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16071` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST and FST (FST 6.2): regular tree languages = bottom-up tree automata; nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). **Non-regular conditions specific to Laplace** are checked in the *verify* step, never encoded in the regex: the affine argument has a *constant* `a > 0` (unilateral) or `a != 0` (bilateral); the **same** delay `a` appears in the step window and in the shifted argument (equality marker `=`); the exponent rate of an `E` factor is constant; a convention label is consistent; the **ROC guard** of the leaf (`Re(s) > ...`) is satisfied by the request's ROC; a damping constant has the right sign. Untrusted text is safe: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the LST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "lt:" kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "V"        # the transform variable t (or s for an inverse request)
             | "C"        # constant w.r.t. the variable (any)   | "C0" "C1" "C2" "Cm1" "Ci"   # value-specialized constants
             | "L"        # affine in V: a*V + b with a a nonzero constant (scale + delay trigger)
             | "Ld"       # delayed argument V - C with constant C >= 0 (causal-shift trigger)
             | "E"        # exp of an affine expression: exp(L) with complex rate (s-shift trigger); "Ed" = damping exp(-C*V) with C > 0
             | "P"        # power V**p with constant p (Gamma rows); "Pn" integer power (factorial rows)
             | "T"        # sin / cos / sinh / cosh of an affine argument (modulation trigger)
             | "Hs"       # step-window factor: H(L), H(Ld), indicator of [a, inf), rect on [a, b]
             | "D"        # Dirac family: delta^(n)(L), comb, derivative of a discontinuous signal
             | "Z"        # periodic function of known period
             | "Q"        # quadratic polynomial in V (Gaussian exponent)
             | "B"        # special-function head: J_n, I_n, K_n, erf, erfc, Gamma, E_alpha, Ei, Si, ...
             | "S"        # sum of catalog-class terms (linearity candidate)
             | "Rs"       # rational function of s (inverse requests): numerator / denominator polynomials
             | "Es"       # delay factor exp(-C*s) on the s side (inverse: shift trigger, C >= 0)
             | "Qs"       # branch-type s expression: sqrt(s), s**alpha, ln(s), exp(-C*sqrt(s))
             | "Ys"       # other s-domain expression (inverse requests)
             | "M"        # matrix / tensor valued (resolvent, transfer matrix)
             | "G"        # general unclassified signal sub-expression
             | "U"        # unclassified
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fdelay, Fdamp, Fper)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (forward leaf n, or inverse leaf n with prefix "Ki")
```

The class lattice used by verify is `V < L < Q` and `Ld < L`, with `E` (and `Ed < E`), `T`, `Hs`, `D`, `Z`, `B`, `P` as separate branches, `S` above sums, and `G` above all (a `G` node can later be proved `L`/`E`/`P` and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `t**2*exp(-3*t)` | `pow/2 V C2` -> `Pn`; `mul/2 Cm3 V` -> `L`; `call:exp/1 L` -> `Ed`; `mul/2 Pn Ed` -> **`Kt**n*e**(a*t)`** (row `t**n * e**(a*t) -> n!/(s - a)**(n+1)`, `n = 2`, `a = -3`) |
| `exp(-2*(t - 3))*sin(5*(t - 3))*H(t - 3)` | `sub/2 V C3` -> `Ld`; `call:H/1 Ld` -> `Hs`; `mul/2 Cm2 Ld` -> `L`; `call:exp/1 L` -> `Ed`; `call:sin/1 mul(C5, Ld)` -> `T`; `mul/2 Ed T` -> `Fdamp`; `mul/2 Fdamp Hs` -> **delay-window fusion** (`Fdelay`), verified: the **same** `Ld` in all three factors |
| `sin(t)*sin(t)` | `call:sin/1 V` -> `T`; `mul/2 T =` -> **squared-trig leaf** (equality marker: row `sin(w*t)**2 -> 2*w**2/(s*(s**2 + 4*w**2))`, derived by the rewrite `(1 - cos(2*w*t))/2`) |
| `sin(t)*sin(2*t)` | `mul/2 T T2`: the marker is **false**; no key; the ladder expands by product-to-sum **because the expansion creates table hits** (7.5) |
| `sum_(n>=0) delta(t - n*T)` | `call:delta/1 Ld` -> `D`; `sum/2 D idx` -> **`Kcomb`** (row `1/(1 - e**(-s*T))`, `Re s > 0`) |
| `1/((s + 1)*(s + 3))` (inverse request) | `add/2 V C1` -> `Ls`; `add/2 V C3` -> `Ls`; `mul/2 Ls Ls`; `div/2 C1 ...` -> `Rs`: **partial-fractions fusion** (7.12), not a table key |
| `exp(-sqrt(s))` (inverse request) | `call:sqrt/1 V` -> `Qs`; `neg/1 Qs`; `call:exp/1 ...` -> `Qs`: **branch-cut inverse** (7.15), table row `e**(-a*sqrt(s)) -> a/(2*sqrt(pi)*t**(3/2))*e**(-a**2/(4*t))` |

## 6.4 Compiling the rule automaton (`LstRuleAutomaton`)

At build time the forward and inverse trees (and the built-in fusion table) are compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[VLQ]`); `U` accepts any signal class.
- **Pattern generation from catalog text**: catalog expressions use `t` for the variable (`s` on the inverse side) and `a, b, w, T, n, p, alpha, c` for constants; the generator tokenizes the expression, maps constants to `C`, `t` to `V`, `a*t + b` to `L`, `t - a` to `Ld`, `e**(a*t)` to `E`, `H(t - a)` to `Hs`, `f(t)` / `g(t)` / `F(s)` to `G`/`U`, and moves each parenthesized side condition (`(a >= 0)`, `(a > 0)`, `(p > -1 real)`, `(n >= 0 integer)`, `(0 < alpha < 2)`) and each **ROC annotation** (`Re(s) > ...`, `-a < Re(s) < a`, `all s`) into a **`DomainGuard` / ROC guard** attached to the leaf; the guard is not part of the regex. A cell that ends in a dangling operator (the pipe-truncation defect of 5.4, `Re(s) >`) is **rejected by the generator** (a build-time format error carrying the container errors `E8172` / `E8180`), never compiled.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `t**n` with `C` exponent loses to `t` (`C1`), which loses to `t**n * e**(a*t)`.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **affine test** (`a` constant, `> 0` unilateral), **delay test** (one common `a >= 0` in step window and argument), **rate test** (the exponent of an `E` factor is linear in `V` with a constant rate), window-width equality, and the leaf's guards. A regex hit alone never decides a match.
- **Set size** *computed*: 1525 pair rows (778 forward + 747 inverse, flat-matchable) against `RegexLimits.max_set_patterns = 4096` -> `ceil(1525 / 4096) = 1` shard, partitioned (if the limit is lowered) by head family; the 437 rule leaves are structural combinators (not flat patterns); the hot set holds only the fusion-trigger transitions (target: tens to low hundreds of patterns). Every `named` leaf (318) has only a name pattern in the `name-*` shard.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the **pair** of tree SHA-256 values (forward container `bf946fc7...`, inverse container `9e97837d...`; catalog SHA in section 19).

### Built-in fusion families (each target is a catalog leaf, a rule, or a property chain)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / chain (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, U)` | `Linearity` (0, 104) | `C` free of `V` |
| Delay window | `mul(call:H(Ld), call:F(Ld))`, `call:F(Ld)` under `Hs` | `Time Shifting` (2, 106): `e**(-a*s) F(s)`; ROC unchanged | equal `a >= 0` in window and argument |
| Scaled delay | `call:F(L)` with `H(L)` | `Scaling With Shift` (787): `(1/a) e**(-b*s/a) F(s/a)` | `a > 0`, `b >= 0` |
| s-shift | `mul(E, G)`, `mul(Ed, G)` | `Frequency Shifting` (3, 105): `F(s - a)`; ROC moves by `Re a` | constant rate |
| Trig / hyperbolic modulation | `mul(T, G)` | ordinals 789-792: `(F(s - i*w) +- F(s + i*w))/2`, `(F(s - a) +- F(s + a))/2` | constant `w`, `a` |
| `t**n` weighting | `mul(pow(V, Cn), G)`, `mul(V, G)` | `s-Domain Differentiation` (8, 9, 109): `(-1)**n F^(n)(s)` | `F` differentiable in the ROC |
| Division by `t` | `div(G, V)`, `div(G, pow(V, Cn))` | ordinals 11, 110, 797-798: `integral(s..inf) F(u) du` | `lim f(t)/t` finite (limits hand-off) |
| Derivative | `call:diff/2 G C` | `First / Second / nth Derivative` (5-7, 107) with initial conditions; jumps 793-795 | side of the initial conditions (7.6) |
| Running integral | `call:integral(0..t)/1 G` | `Time Integration` (10, 108): `F/s`; repeated 796 | ROC `Re s > max(sigma_0, 0)` |
| Convolution | `call:conv/2 G G`, Duhamel `diff(conv(G, G))` | `Time Convolution` (12, 111, 800-802): product | one-sided causal pair; ROC intersection |
| Product of two catalog functions | `mul(K, K)` | `s-Domain Convolution` (13, 803): complex convolution on `Re u = c`; closed rows for `e**(a*t) e**(b*t)`, `t**(a-1) * t**(b-1)` (801: Beta) | abscissae add (7.7) |
| Square (equality) | `mul(U, =)` | squared-trig / squared-hyperbolic leaves instead of a generic product | hash-cons equality |
| Causal power-exponential | `mul(pow(V,Cn), E, Hs)`, `mul(P, Ed)` | `t**n e**(a*t)`, `t**p e**(-a*t)` Gamma rows (822) | `p > -1`, `Re(s + a) > 0` |
| Periodic function | `Z`, `sum(call:F(sub(V, mul(Cn, CT))), idx)` | `Periodic Function` (14): `1/(1 - e**(-s*T)) * integral(0..T) f e**(-s*t) dt`; antiperiodic 805; window extension 806 | `T > 0`, bounded or exponentially bounded |
| Dirac family | `call:delta(Ld)`, `sum(call:delta(Ld), idx)` | impulses, derivatives of delta (795), combs (817-821) | `a >= 0` for the unilateral operator |
| Rational in `s` (inverse) | `div(U, U)` over class `Ls` | partial-fraction rows; `Rs` hand-off (7.12) | proper / improper split |
| Exponential in `s` (inverse) | `mul(Es, U)` | `Inverse Of A Product With Exponential` (I537): `f(t - a) H(t - a)` | `a >= 0` (an advance `e**(+a*s)` has **no** inverse, ordinal I495) |
| Matrix resolvent | `inv(sub(mul(V, I), A))` | ordinals 83-84, 923-926 | `A` constant |
| Sum of catalog terms | `add(K, K)`, `add(S, K)` | `Linearity` | each term transformable; **ROC = intersection**, tight only by 7.7 |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST and FST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The LST uses the regex engine as a lexer and then the compiler's Pratt parser, with the token classes of FST 6.6 (`NUMBER`, `IDENT`, `OP`, `STRING`) and the keyword class

```
KEYWORD  ::= laplace|ilaplace|bilaplace|L|L\*\*\(-1\)|B|ode|pde|tf|ss|step|impulse|stable|routh|H|delta|inf|0-|0\+
```

The catalog's operator spellings `L{f(t)}(s)`, `L**(-1){F(s)}(t)`, `B{f(t)}(s)` are parsed as request nodes (`{...}` groups the argument, the trailing `(s)` names the output variable); `0-` and `0+` are tokens only inside `f(0-)`, `integral(0-..t)` and `lim`. A **ROC annotation** after the expression (`, Re(s) > -1`) is parsed as a guard argument of the request. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16076`).

## 6.7 Intrinsic binding table (`LstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to tree leaves, for leaves that cannot be recognized from shape alone (`BRG` and `STO` entries):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `laplace`, `ilaplace`, `bilaplace`, `laplace_carson`, `laplace_stieltjes`, `ode_solve`, `pde_solve`, `transfer`, `tf`, `ss`, `step`, `impulse`, `bode`, `nyquist`, `stable`, `routh`, `invert_laplace` (numerical), `$eval("laplace ...")`, `$lt` (**PENDING CONVENTION**) |
| Signal atoms | `H`, `delta`, `comb`, `rect`, `sign`, `floor`, `abs`, special functions with catalog leaves (`J_n`, `I_n`, `K_n`, `erf`, `erfc`, `Ei`, `E1`, `Gamma`, `E_alpha`, `Si`, `Ci`) |
| Control libraries | `$std::control` (transfer functions, state space, PID, Routh-Hurwitz, root locus, Lyapunov, Riccati), circuit libraries (F:P09.C02) |
| Signals / ML | `$std::signals` filters, discretisation (ZOH, Tustin, impulse invariance), state-space sequence layers, HiPPO, linear recurrent units, exponential moving average (F:P10.C02) |
| Probability | `$std::numerics` distributions: `E[e**(-s*X)]` of exponential, gamma, Erlang, phase-type, mixtures, queue models (F:P09.C03) |
| Advanced math | `$std::advmath` differential equations, series approximation, asymptotics (Watson, Tauberian) |
| Layers / activations | Sentinel activation registry (`Activation("<name>")`) via `NamedClass` (F:P04: 318 leaves) |
| Linear algebra | `$std::linalg`: resolvent, matrix exponential, Faddeev-LeVerrier, controllability / observability matrices |

A signal intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the layout of the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `laplace-regex.csv`, `laplace-regex-sets.csv`, `laplace-id-map.md` (and the `inv-` counterparts). **These files are not produced by this specification** (design only).

**Permanent ids (design).** Neither catalog has an id column, so the LST allocates ids by the word layout `word32 = bank << 16 | pid` with **`bank = 0x0012` forward, `0x0013` inverse** (**PENDING CONVENTION**; the integral engine uses bank `0x0000`, the FST `0x0010 / 0x0011`) and `pid = block << 8 | slot`, where `block` = global chapter index in catalog order and `slot` = position of the leaf in its chapter, appended **never reused**. Under the **wide-chapter rule** (`ceil(n/256)` blocks) the forward chapter `F:P06.C01` (276 leaves) takes two consecutive blocks, so the 22 forward chapters use 23 blocks `0x00..0x16`; the inverse chapters `I:P02.C02` (413) and `I:P05.C01` (280) take two blocks each, so the 10 inverse chapters use 12 blocks `0x00..0x0B` (*computed*). A regex hit carries the permanent id, resolved to the leaf through the tree's `pid_to_leaf[]` table, then to the 8-byte hot leaf; ordinals change on rebuild, ids do not.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7), `named` leaves |

## 6.9 Forward and reverse keys: how the inverse subtree is matched `[TEC]`

The two-key scheme of FST 6.9 (`TecPairIndex { fwd_phf, rev_index }`) is used as specified. The forward tree keys each pair by the FNV-1a of its **time-side** text; the inverse tree's native chapters (`I:P01.C02`, `I:P05.C01`, `I:P03.C01`) key the **s-side** text, and `I:P02.C02` (`MIR`) is the role-swapped forward table. Instantiation facts (*computed*): the reverse index covers the **460 non-activation forward rows** (the key is the canonical s-side text with the ROC removed): **443 distinct reverse keys**, 17 extra rows resolved by shape and guard; the 318 activation rows are **excluded** from the reverse index because their result column is a descriptive tag (all 778 rows would give only 451 distinct keys, with 85 identical definition tags colliding). Consequences:

- an inverse lookup `ilaplace(Y, s, t)` first probes the **native inverse PHF**, then the **reverse index**; a hit in the reverse index is exactly an `I:P02.C02` mirror row without a second copy in the matcher;
- the **ROC of the request** selects between the entries that share an s-side expression: `1/(s + 1)` with `Re s > -1` is `e**(-t) H(t)`, with `Re s < -1` the left-sided `-e**(-t) H(-t)` (ordinal 758); a reverse hit whose ROC guard does not contain the request's ROC is **not a hit**;
- the convention label of the hit decides the **conversion** applied before the result is returned (7.2).

---

# 7. THE TECHNIQUE LADDER AND THE TRANSFORM-ENGINE CORE

## 7.1 Order, rung contract and early exit

A request that is not satisfied directly by an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified closed form, distribution or inversion program), **Reduced** (a new, strictly simpler sub-request; the rung's identity is recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable". Rung number = `LstTechnique` value + 1.

| # | Rung (`LstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 1 | `Table` — forward PHF / reverse PHF / regex flat match (7.4) | signal (or s-expression) head matches a leaf whose ROC guard holds | no |
| 2 | `Linearity` — sums and constant factors; ROC intersection (7.3, 7.7) | `add`/`sub`/`mul(C, U)` at the root | no |
| 3 | `Delay` — causal shift, window, advance (7.3, 7.11) | `H(t - a)` window, `F(Ld)` | no |
| 4 | `SShift` — s-shift, trig / hyperbolic modulation (7.3) | `E`, `T` factor times `G` | no |
| 5 | `Scale` — `f(a*t)`, reversal (bilateral only), scaled delay | `F(a*t + b)` | no |
| 6 | `Derivative` — derivative with initial conditions, `t**n` weighting, `1/t` division, running integrals (7.3, 7.6) | those wrappers | yes |
| 7 | `ProductConv` — convolution, Duhamel, product (complex convolution), squares (7.5) | two non-constant factors, `conv` | yes |
| 8 | `Periodic` — periodic / antiperiodic / window extension, combs (7.11) | class `Z`, periodization | yes |
| 9 | `Special` — Gamma kernels, Gaussian-erfc completion, Bessel / Mittag-Leffler / fractional-power rows, logarithms (7.15) | class `B`, `P`, `Q` | yes |
| 10 | `Distribution` — impulsive part at the origin, derivatives of discontinuous signals, `0-`/`0`/`0+` conversion (7.6) | `D`, `Impulsive` flag | yes |
| 11 | `ValueTheorem` — initial / final value and asymptotic queries with guards (7.8) | `ValueThm` request | no |
| 12 | `Ode` — ODE / integro-differential / delay equations solved in `s` (7.9) | `Ode`, `IntegroDiff`, `DelayEq` | no (entry rung) |
| 13 | `Pde` — PDE in time, ODE in the space variable (7.9) | `Pde` | no (entry rung) |
| 14 | `Transfer` — transfer-function algebra, stability, responses, state space (7.10) | `Transfer`, `Stability`, `MatrixResolvent` | no (entry rung) |
| 15 | `PartialFractions` — rational `F(s)` (7.12) | inverse of class `Rs` | no |
| 16 | `Residue` — Bromwich closing contour via the residue engine (7.13) | inverse of meromorphic `F` (finite or infinite poles) | yes |
| 17 | `BranchCut` — Hankel / branch-cut contours, Stieltjes inversion, series inversion (7.15) | inverse of class `Qs` | yes |
| 18 | `Sibling` — Fourier / Z / Mellin / Hankel hand-off (10.8) | imaginary-axis specialisation, sampled data, power laws, radial kernels | yes |
| 19 | `Integral` — defining integral through the IST (10.2) | table miss, Laplace-type integral | yes |
| 20 | `Numeric` — quadrature, Gauss-Laguerre, numerical inversion with method choice (7.14, 7.17) | all above `Pass`, or cost model says cheaper | no (always last in the symbolic wish) |

**Direction-specific entry.** *Forward*: rungs 1-11, then 9 / 18-20. *Equation requests* enter at rung 12-14, which call the forward ladder for the data, solve in `s`, and call the inverse ladder for the solution. *Inverse*: rung 1 over the native inverse PHF **and** the reverse index (ROC-aware), then 2-6 (mirrored property rules of I:P01.C01), 10 (impulsive part by division), 15 for rational `F`, 16 for meromorphic `F`, 17 for branch-type `F`, 18-20. *Ill-posed inverse* (class `ILL`): rung 20 only, with regularisation (7.12, rung 9 of the inverse ladder).

**Reduction measure.** Every `Reduced` step must lower a well-founded measure `mu(request) = (wrapper_depth, node_count, sibling_hops_left)` in lexicographic order. A rung that cannot show a decrease returns `Pass`. This is the *global termination guard*; with it the ladder runs at most `ladder_budget` rung applications (target default 256 per request) before `E16077`. Unlike the FST there is **no duality rung** (`L{L{f}}` is not a transform of `f` at the same point); the only rung that can raise `node_count` is `Sibling`, guarded by `sibling_hops_left` (start value 1: the Fourier hand-off may call back at most once, 10.8).

---

## 7.2 `[TEC]` Convention registry and automatic conversion — Laplace instantiation

**Definition (catalog convention A).** The kernel `e**(-s*t)` on `s = i*w` is **the angular, non-unitary Fourier convention A** of FST 7.2 (`ca = 1`, `cb = -1`: forward scale `1`, inverse scale `1/(2*pi)`), because the Bromwich inverse `f(t) = (1/(2*pi*i)) integral F e**(s*t) ds` becomes `(1/(2*pi)) integral F(i*w) e**(i*w*t) dw` under `ds = i*dw`. The Laplace-specific fields live in `LapConvention` (3.1):

| label | name | sidedness | kernel | key facts | `1` / `delta` transforms to |
| :-: | :--- | :--- | :--- | :--- | :--- |
| A | **unilateral `0-` (catalog default)** | `Uni0m` | `e**(-s*t)`, `t >= 0-` | `L{f'} = s F - f(0-)`; impulses at the origin included | `delta(t) -> 1` (all `s`); `H(t) -> 1/s` |
| B | bilateral | `Bilateral` | `e**(-s*t)`, `t in R` | ROC is a strip; `B{f} = L{f H} + L{f(-t) H(t)}(-s)`; Fourier link at `s = i*w` | `delta(t) -> 1`; `1` has **no** transform (empty ROC) |
| C | unilateral `0+` / function convention | `Uni0p` / `Uni0` | `e**(-s*t)`, `t > 0` | `L{f'} = s F - f(0+)` (classical derivative); the table rows are written for `Uni0`: values at the single point `t = 0` do not matter, impulses at `0` are **excluded** | `delta(t) -> 0` (under `Uni0p`) |
| D | moment-generating / sign-flipped | `Uni0m` or `Bilateral`, `sign = +1` | `e**(+s*t)` | `M_X(u) = E[e**(u*X)] = B{f_X}(-u)` (ordinals 88, 782); ROC reflected | `H(t) -> -1/u`, `Re u < 0` |
| E | Laplace-Carson | `Uni0m`, `carson = 1` | `s * integral f e**(-s*t) dt` | operational calculus: `p F(p)`; `1 -> 1`, `e**(-a*t) -> p/(p + a)` | `H(t) -> 1` |

All five derive from the single kernel; **no pair is stored five times**. Conversions are exact rewrites on the result expression (checked against the catalog statements of ordinals 1, 88, 726-727, 761):

| conversion | rewrite | ROC change |
| :--- | :--- | :--- |
| A -> C (`Uni0m` -> `Uni0p`) | `F_C(s) = F_A(s) - P(s)`, `P` the polynomial `sum c_k s**k` of the **impulsive part at the origin** (`delta^(k)(t)` terms, 7.6); the derivative rule's `f(0-)` is replaced by `f(0+)` | unchanged |
| A -> B (causal) | `B{f H}(s) = L{f}(s)`, label B on a right-sided signal | unchanged (right half-plane) |
| A -> D | `F_D(u) = F_A(-u)` | `Re u < -sigma_0` (reflected) |
| A -> E | `F_E(s) = s F_A(s)` | unchanged |
| A -> Fourier (`s = i*w`) | `F{f}(w) = F_A(i*w)` | **only if** `0 in ROC` (guard `sigma_lo < 0 < sigma_hi`); on the boundary the FST supplies the boundary-value distribution (10.8) |

*Checked numerically*: for `f = e**(-t) H(t)` (exponential density), `E[e**(u*X)] = 1/(1 - u)` for `u < 1`; at `u = 0.4` the defining integral gives `1.666667` (formula `1.666667`) and the conversion A -> D of `1/(s + 1)` (`Re s > -1`) is `1/(1 - u)` (`Re u < 1`). The Laplace-Carson factor gives `s/(s + 1) = 0.666667` at `s = 2`. The delta weight: `L_{0-}{delta(t) + e**(-t)} = 1 + 1/(s + 1)` whereas `L_{0+}` of the same distribution is `1/(s + 1)`.

**Atom scaling rules** for the conversions (the part generic substitution gets wrong):

| s-domain atom `u(s)` | under `s -> -u` (A -> D) | note |
| :--- | :--- | :--- |
| `1/(s - a)`, ROC `Re s > Re a` | `-1/(u + a)`, ROC `Re u < -Re a` | right-sided becomes left-sided |
| `e**(-a*s)` (delay, `a >= 0`) | `e**(a*u)` | an *advance* in `u`; legal only as a bilateral / MGF object |
| `1/s**n` | `(-1)**n/u**n` | pole at the origin keeps its order |
| `sqrt(s)`, `s**alpha` | `sqrt(-u)`, `(-u)**alpha` | **branch**: principal branch of the argument `-u` (guard `branch = 1`) |
| `(s*I - A)**(-1)` | `-(u*I + A)**(-1)` | matrix |

**Request convention, default and inference.** In priority order: an explicit field (`LstConfig.convention`, per-call argument; spelling **PENDING CONVENTION**), a convention annotation in `$eval` text (`L_0+{...}`, `B{...}`), the callee's documented convention (`$std::control`: unilateral `0-` with explicit initial states; `$std::signals` discretisation: `0-`), else **A**. Probability requests (`E[e**(-s*X)]`, `X >= 0`) use label A on the density (the Laplace-Stieltjes transform of the distribution function, ordinals 772, 782-784, 785); `E[e**(u*X)]` uses label D. A convention is **never inferred from numeric values**. Initial conditions without a side annotation are read as `0-` and flagged (`Uni0`); an operand of one theorem with a conflicting sidedness is converted first, and `E16074` is raised when a conversion is not defined (an impulse at the origin under `Uni0p`, a bilateral request whose operand has an empty ROC).

**Contour direction.** The inverse integrand `F(s) e**(s*t)` has `abs(e**(s*t)) = e**(Re(s)*t)`: it decays in the **left** half-plane iff `t > 0` (labels A, B, C, E); for label D (`e**(+s*t)`) the roles flip (`close_up(c, t)` of the registry, FST 14, returns the side). The Bromwich abscissa `c` must exceed `sigma_a` of the transform (7.13); for a delay factor `e**(-a*s)` the left arc estimate holds only for `t > a` and the right arc gives zero for `t < a` (ordinals I502, I531).

---

## 7.3 `[TEC]` The property application engine — Laplace instantiation

**Wrappers.** A signal expression is parsed (Stage A/B) into a *property chain* around a core. Wrapper kinds and the catalog rules that implement them (forward ordinals of the containers; inverse mirrors are I:P01.C01 ordinals 0-17):

| Wrapper `P[g]` | Rewrite `L[P[g]] -> Phi_P(L[g])` (label A) | Forward ordinals | Inverse ordinals | ROC rule (7.7) |
| :--- | :--- | :-: | :-: | :--- |
| sum / constant | `a*G + b*H` | 0, 104 | 0 | `ROC >= ROC(g) intersect ROC(h)` (tight only by 7.7) |
| delay `g(t - a) H(t - a)`, `a >= 0` | `e**(-a*s) G(s)` | 2, 106, 794 | 4 | unchanged |
| non-causal advance `g(t + a)` | `e**(a*s) (G(s) - integral(0..a) g e**(-s*t) dt)` | 788 | — | unchanged; the partial integral is an IST request |
| scaled delay `g(a*t - b) H(a*t - b)` | `(1/a) e**(-b*s/a) G(s/a)` | 787 | — | `Re s > a*sigma_0` |
| s-shift `e**(a*t) g` | `G(s - a)` | 3, 105 | 3 | `sigma -> sigma + Re a` |
| complex / trig / hyperbolic modulation | `G(s + i*w)`; `(G(s - i*w) +- G(s + i*w))/2`; `(G(s - a) +- G(s + a))/2` | 789-792 | derived | shifted by `0` or `+- Re a` |
| scaling `g(a*t)`, `a > 0` | `(1/a) G(s/a)` | 4 | 5 | `Re s > a*sigma_0` (bilateral: both ends scaled) |
| reversal `g(-t)` | `G(-s)` (bilateral only) | — | — | `(-sigma_hi, -sigma_lo)` |
| derivative `g^(n)` | `s**n G(s) - sum s**(n-1-k) g^(k)(0-)` | 5, 6, 7, 107 | 6, 536, 897 | `>= ROC(g)` |
| derivative with jumps | `s G - g(0+) - sum_k e**(-t_k s) jump_k` | 793 | — | `>= ROC(g)` |
| weight `t**n g` | `(-1)**n G^(n)(s)` | 8, 9, 109 | 8 | unchanged |
| running integral | `G(s)/s`; repeated `G/s**n` | 10, 108, 796 | 7, 896 | `Re s > max(sigma_0, 0)` |
| division `g/t` | `integral(s..inf) G(u) du`; `g/t**n` | 11, 110, 797-798 | 9, 906 | unchanged |
| convolution `g * h` | `G H` | 12, 111, 800-802 | 10, 515 | `ROC(g) intersect ROC(h)` |
| Duhamel | `s G H` | 802 | — | as convolution |
| product `g h` | `(1/(2*pi*i)) integral G(u) H(s - u) du` on `Re u = c` | 13, 803 | — | **Minkowski sum** of the abscissae (7.7) |
| periodization | `(1/(1 - e**(-s*T))) integral(0..T) g e**(-s*t) dt` | 14, 805-808 | — | `Re s > 0` (bounded `g`) |
| parameter derivative | `d/da L{g(t, a)} = L{d g/d a}` | 799 | — | unchanged (Leibniz certificate, 10.1) |
| fractional integral / derivative | `s**(-alpha) G`; `s**alpha G - sum s**(alpha-1-k) g^(k)(0)` | 85-87, 809-811 | 68, 901 | `>= ROC(g)`, `Re s > 0` for the kernel |

**Algorithm (deterministic normal form).**

```
transform(node, conv):                                        # returns LstResult
    n <- canonicalize(node)                                   # merges nested affine wrappers: g(a1*(a2*t+b2)+b1) -> g((a1*a2)*t + (a1*b2+b1)); delay and scaling merged into one scaled delay (787)
    if table_hit(n) and roc_guard_ok(hit, request_roc): return instantiate(hit, conv)      # rung 1, with convention conversion (7.2)
    for W in NORMAL_ORDER:                                    # sum, constant, scaled delay, s-shift, derivative/weight, integral, convolution/product
        if outermost_wrapper(n) is W:
            children <- transform(child_i, conv) for each operand of W     # strictly smaller measure
            return compose(Phi_W, children)                   # includes ROC algebra, space, type, flags (7.6, 7.7)
    return Pass
```

**Termination and determinism.** With `d(n)` the number of wrapper nodes on the longest root-to-leaf path and `|n|` the node count, every rule replaces a node by calls on its operands, each strictly smaller in `(d, |n|)` lexicographic order. The loop is finite with at most `|n|` rule applications; **there is no duality rule, so no ping-pong potential is needed**. **Confluence**: delay and scaling do **not** commute (`scale_a(delay_b g) = delay_(b/a)(scale_a g)`), but canonicalisation merges them into the single *scaled delay* of ordinal 787 before the normal order applies; s-shifts commute with each other and with scaling up to the ROC shift rule; derivatives and weights commute up to the Leibniz terms. The engine fixes `NORMAL_ORDER` (sum, constant, scaled delay, s-shift, derivative/weight, integral, convolution/product), so the derivation and the **trail are unique** and independent of lane count.

*Worked chain* (Example B, section 17): `exp(-2*(t - 3))*sin(5*(t - 3))*H(t - 3)` is `delay( s-shift( sin ) )`: the outermost wrapper is the delay (rule 2/106), its operand is `e**(-2*u) sin(5*u)` with `u = t - 3`, an s-shift by `a = -2` (rule 3/105) of the table row `sin(w*t) -> w/(s**2 + w**2)`, `w = 5`: `e**(-3*s) * 5/((s + 2)**2 + 25)` with `Re s > -2`. Two rule applications, one table hit.

---

## 7.4 `[TEC]` Pair lookup by regex flat line — Laplace instantiation

Procedure and cost as in FST 7.4. Forward: the canonical signal text (constants parameterised) is hashed (FNV-1a, 32 bit) and probed in the forward PHF; the leaf's guards and convention label are then checked; the leaf's result program is instantiated with the bound constants, its **ROC guard is evaluated against the request** (`Re(s) > -Re(a)` with the bound `a`), and the result is **converted** (7.2). Inverse: the canonical s-side text is probed in the native inverse PHF, then in the reverse index of the forward tree (6.9). Laplace-specific rules:

- A leaf whose guard fails is **not** a hit: `t**p` with `p <= -1` has no Laplace transform (ordinal 735; the catalog row requires `p > -1`) and re-routes to the finite-part / Mellin route (10.8) or to `E16072`; `e**(a*t)` always has one (ROC `Re s > Re a`), but `e**(a*t**2)`, `e**(e**t)` do not (7.7).
- **Constants are parameters**: `a`, `b`, `w`, `T`, `n`, `p` are bound by the matcher; a leaf with a *literal* (`1/sqrt(t)`, `ln(t)`, `Ai`-type rows) matches that literal only.
- **Causal versus bilateral rows**: `e**(-a*t**2)` has two rows (causal: `(1/2) sqrt(pi/a) e**(s**2/(4*a)) erfc(s/(2*sqrt(a)))`, all `s`; bilateral: `sqrt(pi/a) e**(s**2/(4*a))`, all `s`) and `e**(-a*|t|)` only a bilateral one; the request's sidedness selects.
- **Duplicates** (5.4) resolve by branch scope and convention label; when two duplicates both fire and differ, the build reports a catalog defect.
- **Cost**: `O(1)` per probe, at most two probes (CHD), the shard run only on fusion-trigger nodes.

---

## 7.5 `[TEC]` Composite recognition — Laplace instantiation

The recogniser of FST 7.5 (`split_sum`, `extract_constants`, `merge_algebra`, peel wrappers in `NORMAL_ORDER` until a core is reached) is used unchanged. Recognition cases:

| Case | Recognised as | Result |
| :--- | :--- | :--- |
| `catalog_f(a*t - b) H(a*t - b)` | scaled delay chain | `(1/a) e**(-b*s/a) F(s/a)` (converted) |
| `e**(a*t) * g(t)` | s-shift | `G(s - a)`; ROC moves by `Re a` |
| `cos(w*t) g`, `sin(w*t) g`, `cosh(a*t) g` | modulation | `(G(s -+ i*w))/2` forms |
| `g(t) * g(t)` (equality marker) | square | **closed squared rows** when present (`sin**2`, `cos**2`, `sinh**2`), else the complex convolution `(1/(2*pi*i)) G * G` |
| `g(t) * h(t)` (no marker) | product theorem | **s-side convolution table**: `e**(a*t) e**(b*t) = e**((a+b)*t)`, `t**(a-1) t**(b-1) = B(a, b) t**(a+b-1)`, trig products by product-to-sum (expansion that creates table hits), `delta`-shifts; else numeric (7.17) |
| `conv(g, h)`, `integrate(g(u)*h(t-u), u, 0, t)` | convolution theorem | `G(s) H(s)` and, if the product is a table row, the convolution **has a closed form**: *the engine evaluates convolution integrals by transforming* (`e**(-t) H * e**(2*t) H = (e**(2*t) - e**(-t))/3`, 17.7) |
| `t**n * g(t)` | s-differentiation | `(-1)**n G^(n)(s)`, differentiation by the derivative GST (10.1) |
| `diff(g, t, n)` | derivative | `s**n G - sum s**(n-1-k) g^(k)(0-)` with the side-aware initial values |
| `add(K, K)`, `add(S, K)` | linearity | termwise; ROC by intersection; **no split** when a part has no transform (empty ROC) |
| `sum_(n>=0) g(t - n*T)` | periodization | `G(s)/(1 - e**(-s*T))` for a window `g` supported on `[0, T]` (806) |
| `f(t)*H(t - a)` with `f` not a catalog function | delay of a shifted function | `e**(-a*s) L{f(t + a)}` (ordinal 788): an `f(t + a)` rewrite, then a table or ladder hit |

The recogniser **never expands blindly**: `sin(w*t) -> (e**(i*w*t) - e**(-i*w*t))/(2*i)` is used only when no `sin` row applies; products of sums are expanded only when an expansion creates a table hit (cost-checked, 9.2).

---

## 7.6 `[TEC]` Distribution-valued transforms, sidedness and the initial-value distributions `0-`, `0`, `0+`

**Result type.** Every `LstResult` carries `value_type`: `Function`, `Distribution` (an **impulsive part** `sum c_k delta^(k)(t - a_k)`, `a_k >= 0`), `Measure` (Laplace-Stieltjes, ordinals 772-773) or `Series` (comb / infinite-pole sums, ordinals 817-821). The Laplace transform is defined on distributions supported in `[0, inf)` (or `[t0, inf)`) of exponential type: the transform is a **holomorphic function of exponential type** (growing at most like a polynomial times `e**(-a*Re s)`), so there are no singular-support / principal-value issues of the Fourier case; the impulsive part is the polynomial / exponential-polynomial part of `F(s)` as `Re s -> +inf`.

**Atoms** (label A): `delta^(n)(t - a) <-> s**n e**(-a*s)` (all `s`, ordinal 795); `H(t - a) <-> e**(-a*s)/s`; `t**n <-> n!/s**(n+1)`; `Sum_(n>=0) delta(t - n*T) <-> 1/(1 - e**(-s*T))` (`Re s > 0`); alternating comb `1/(1 + e**(-s*T))`; weighted comb `Sum c**n delta(t - n*T) <-> 1/(1 - c e**(-s*T))` with ROC `Re s > ln(abs(c))/T` (*checked*: `c = 0.5`, `T = 1`, `s = 0.2`: series `1.693094`, closed form `1.693094`); the two-sided comb `Sum_(n in Z) delta(t - n*T)` has `Sum e**(-n*s*T)` which converges **nowhere** (empty ROC, ordinal 821): `E16072`, the distribution is a Fourier object (10.8).

**The three initial-value conventions.**

| Convention | derivative theorem | what a jump at the origin does |
| :--- | :--- | :--- |
| `0-` (default, label A) | `L{f'} = s F - f(0-)`, `f'` the **distributional** derivative | a jump `f(0+) - f(0-)` is a `delta` term **inside** `f'`, so it is in `L{f'}`; impulses at `0` are in `L{f}` |
| `0+` (label C, classical) | `L{f'} = s F - f(0+)`, `f'` classical (no `delta`) | the jump is *outside* `f'`; `L{f'}_{0+} = L{f'}_{0-} - (f(0+) - f(0-))` |
| bilateral (label B) | `B{f'} = s B{f}` with **no** initial term | the initial value is absorbed in the strip; `f` must have a transform on a strip |

*Checked* (Example C): `f = e**(-t) H(t)`, so `f(0-) = 0`, `f(0+) = 1`, `f' = delta(t) - e**(-t) H(t)` (distributional). `L{f'}_{0-}(s) = s/(s + 1) = 1 - 1/(s + 1)`; the classical derivative `-e**(-t)` on `t > 0` has `L = -1/(s + 1) = s F - f(0+)`; at `s = 0.7` the two are `0.411765` and `-0.588235` (quadrature of `-e**(-t) e**(-0.7 t)`: `-0.588235`); they differ by exactly `f(0+) - f(0-) = 1`.

**Initial conditions for equations.** The ODE planner (7.9) works at `0-`. A user condition at `0+` is converted by the **jump relations** obtained by polynomial division of the input's impulsive part through the system: for `y'' + y = c*delta(t)` with zero state at `0-`, `Y = c/(s**2 + 1)`, `y = c sin(t) H(t)`, so `y(0+) = y(0-) = 0` and `y'(0+) = y'(0-) + c`. The conversion is part of the trail; an order-`n` system driven by `delta` jumps its `(n-1)`-st derivative by the leading-coefficient reciprocal.

**Operation legality** (the rule that prevents invented answers):

| Operation | Defined when | Otherwise |
| :--- | :--- | :--- |
| `smooth * u`, `H * smooth` | smooth factor, `u` a distribution supported in `[0, inf)` | — |
| `delta(t - a) * phi(t)` | `phi` continuous at `a`: `phi(a) delta(t - a)` | `E16072` if `phi` is itself discontinuous at `a` |
| `u * v`, both singular at one point | **never in the time domain**: `delta(t) * delta(t)`, `H(t) * delta(t)`, `delta(t) * delta'(t)` | `E16072` |
| `u conv v` | **always**, for distributions supported in half-lines bounded below (the convolution algebra of causal distributions: Titchmarsh theorem, ordinal 917; Mikusinski calculus, 918); `F{u conv v} = F{u} F{v}` | (bilateral, two-sided supports: needs a common strip, 7.7) |
| pointwise value of a `Distribution` at `t = a_k` | never | `E16075`: only pairing with `e**(-s*t)` (the definition of its transform) or evaluation of its regular part |
| sum | always; impulsive parts add; ROC intersects | — |

**Existence and exponential order.** A *locally integrable* `f` of exponential order `sigma_0` (`limsup ln abs(f(t))/t = sigma_0`, ordinal 733) has an absolutely convergent transform for `Re s > sigma_0` (existence theorem, 732, 17). Order is **sufficient, not necessary** (ordinal 734: `2*t*e**(t**2) cos(e**(t**2))` has a transform): **failure to prove an order is not a proof of non-existence**. Non-existence is proved only when divergence is shown (the limits hand-off gives `leading_exp > ...` and the integral diverges for every `s`): `e**(t**2)`, `e**(e**t)`, `1/t` (ordinal 735) are `ProvenNone` with `E16072`; an *unproved* case is `Unknown` space, and in `strict` mode `E16075`.

**Pairing stamp for distributions.** `L{u}(s) = <u, e**(-s*t)>`; the distribution stamp compares the result with the pairing against `e**(-s_j*t)` for deterministic real `s_j` in the ROC (the pairing is the *definition*, so this checks the algebra, not the definition) and against one **odd-derivative** test (`t e**(-t)`-type) to expose a missing `delta'` term.

---

## 7.7 `[TEC]` ROC propagation and the region algebra — strips, half-planes, abscissae

**The ROC object** (`LapRoc`, 3.1) is an interval of `Re s`: `RightHalf` (`Re s > sigma_c`), `LeftHalf`, `Strip` (`sigma_1 < Re s < sigma_2`), `Entire` (finite-duration signals, compact support, ordinal 757), `Empty`. `sigma_a >= sigma_c` records the abscissa of absolute convergence (ordinals 728-729; equal for non-negative `f` and then **the abscissa is a singularity of `F`**: Landau-Pringsheim, 730-731); `conditional = 1` when `sigma_c < sigma_a`. `F` is holomorphic in the open ROC, `F^(n)` is `(-1)**n L{t**n f}` there (736), `F(s) -> 0` as `Re s -> +inf` (737; the exception is a `delta` component).

**The algebra** (every rule is exact on the ROC and says what it does to `tight`):

| Operation | ROC of the result | `tight` |
| :--- | :--- | :--- |
| sum / linear combination `a f + b g` | **`ROC(f) intersect ROC(g)`** is a **subset** of the true ROC (ordinal 0: `ROC >= ...`) | `0` unless the pole set shows no cancellation; **if the intersection is empty and the signals are two-sided, the transform of the sum does not exist** (`E16072`) |
| convolution `f * g` | `ROC(f) intersect ROC(g)` | as sum |
| delay `e**(-a*s)`, `a >= 0` | unchanged | unchanged |
| s-shift `e**(a*t) f` | `sigma -> sigma + Re a` at both ends | unchanged |
| scaling `f(a*t)`, `a > 0` | `sigma -> a*sigma` at both ends | unchanged |
| reversal `f(-t)` (bilateral) | `(sigma_1, sigma_2) -> (-sigma_2, -sigma_1)` | unchanged |
| derivative, `t**n` weight, `f/t` | unchanged (`>=` for derivative of non-rational) | unchanged |
| integral `integral(0..t) f` | `Re s > max(sigma_0, 0)` | unchanged |
| product `f g` (complex convolution) | **Minkowski sum** of the strips: `(sigma_1f + sigma_1g, sigma_2f + sigma_2g)`; right-sided: `Re s > sigma_f + sigma_g` | `0` |
| periodic `f` with bounded period function | `Re s > 0` | `1` (the poles `s = 2*pi*i*k/T` lie on `Re s = 0`) |
| bilateral right-sided / left-sided / finite-duration `f` | right half-plane / left half-plane / `Entire` (ordinals 755-757) | by poles |
| matrix resolvent `(s*I - A)**(-1)` | `Re s > max Re lambda_i(A)` (ordinal 83) | `1` |
| `F(s)` with delay factors `e**(-a_j s) R_j(s)` | intersection of the `R_j` regions (delays do not move it) | by poles |

**`tight` and cancellation.** A sum's ROC can be **larger** than the intersection: `f = e**(t) H(t)` (`Re s > 1`) and `g = -e**(t) H(t) + e**(-t) H(t)`; `f + g = e**(-t) H(t)` has `Re s > -1`. The engine therefore marks the intersection `tight = 0` until the **pole set of the total** is computed (partial-fraction cancellation through the PF peer for rational results, residues for meromorphic ones): the ROC of the total is then `Re s > max Re(poles of the total)` (right-sided) and **that**, not the intersection, is stamped (*checked*, Example G). For non-rational closed forms without a pole analysis the intersection is published with `tight = 0`, never asserted as exact.

**Uniqueness and the role of the ROC** (ordinals 740-743, 758): equal transforms on a half-plane give equal functions (Lerch, a.e.; null functions are identified); but the **same expression with different ROC is a different signal**: `1/(s + 1)` is `e**(-t) H(t)` for `Re s > -1` and `-e**(-t) H(-t)` for `Re s < -1` (*checked*: at `s = -2` the second signal's bilateral integral is `-integral(-inf..0) e**(t) dt = -1 = 1/(s + 1)`). A bilateral inverse request **requires** the ROC (or a policy): rational `B(s)` with poles left of the strip give right-sided terms, poles right of the strip left-sided terms (I498); missing ROC on a bilateral request is `E16074` (container `E8174` carried in the detail); unilateral requests default to `Re s > max Re(poles)` (and the default is recorded in the trail).

**Existence facts feeding the ROC.** The exponential order `sigma_0` comes from the limits hand-off (`leading_exp` of `abs(f)`, 10.5) or from the leaf's guard; the singular set (poles, branch points, essential singularities) of `F` comes from the PF / residue peers or from the leaf. For a causal signal `sigma_a` is the supremum of `Re` of the singular set when `F` is meromorphic with non-negative `f`; otherwise it is the abscissa certified by the growth bound.

**Fourier link guard.** `B{f}(i*w) = F{f}(w)` is legal iff `sigma_lo < 0 < sigma_hi` (ordinal 761, stable causal systems 760); when the imaginary axis is the boundary (poles at `s = i*w0`) the Fourier transform exists only as a boundary-value distribution (`1/(s - i*w0) -> -i*P.V. 1/(w - w0) + pi*delta(w - w0)` by Sokhotski-Plemelj) and the request is handed to the FST (10.8); with poles in the right half-plane the signal is not Fourier-transformable (`E16072` on the Fourier side, with the Laplace result kept).

**Plancherel form.** For `f` with `e**(-sigma*t) f in L2` and `sigma > sigma_a`: `integral(0..inf) abs(f)**2 e**(-2*sigma*t) dt = (1/(2*pi)) integral abs(F(sigma + i*w))**2 dw` (ordinal 804). *Checked*: `f = e**(-t) H(t)`, `sigma = 0.5`: both sides are `1/(2*(1 + sigma)) = 1/3` (the frequency-side quadrature over `[-4000, 4000]` gives `0.333254` plus the exact tail `1/(pi*4000) = 7.96e-5`, total `0.333333`).

If no ROC is proven, the request is `E16072` (`LstUndefined`) when non-existence is proved and `E16075` in `strict` mode when it is merely not established.

---

## 7.8 Initial / final value theorems and asymptotics: guards (Laplace-specific)

Value theorems are **queries** (`ValueThm` request, rung 11) answered with a **guard certificate**; the engine never evaluates `lim s*F(s)` without the guard (ordinals 15-16, 744-753).

**Initial value** `f(0+) = lim_(s->inf) s F(s)` (15, 744): valid when `f` is continuous at `0+` with finite `f(0+)` and `f'` has a transform. Algorithm: (1) **split the impulsive part**: polynomial division `F = P(s) + F_sp(s)` (`P` of degree `>= 0` is `sum c_k s**k`, i.e. `delta^(k)` terms at `0`, I904, I907-908); (2) `f(0+) = lim s F_sp(s)` = (leading coefficient ratio) with `r = deg Q - deg P_num` the relative degree: `f(0+) = b_m/a_n` if `r = 1`, `0` if `r >= 2` (I909), and `f` is `r - 2` times continuously differentiable (I910); (3) `f'(0+) = lim s (s F_sp - f(0+))` (745, I911); (4) power-law behaviour `F ~ c*Gamma(p+1)/s**(p+1)` gives `f ~ c t**p` (746, Watson, 1002-1004). A **non-rational** `F` goes through the asymptotics of `F` as `s -> +inf` (limits hand-off) and is reported as an asymptotic statement, never as a value, unless a closed form is found.

**Final value** `f(inf) = lim_(s->0) s F(s)` (16, 747). **Guard (strong):** `s F(s)` is analytic on `Re s >= 0` — for rational `F`: after **exact cancellation** of common factors of numerator and denominator (polynomial gcd through the factor / expand peer; a pole removed by cancellation is *not* a pole, ordinal 892 of the inverse catalog) every pole of `F` lies in the open left half-plane except possibly a **simple** pole at `s = 0`. Then the limit exists and the value is returned. **Failure classification** (the certificate for `E16072`, with the pole as evidence):

| Pole structure of `s F(s)` | Behaviour of `f` | Result |
| :--- | :--- | :--- |
| a pole with `Re p > 0` and non-zero residue (748-749: `e**t -> s/(s-1)`) | grows like `e**(Re p * t)` (Darboux / large-`t` from singularities, 1005) | `E16072`: no limit, divergence certificate |
| simple poles on the imaginary axis `s = +- i*w0`, `w0 != 0` (748: `sin(t)`: `s F = s/(s**2 + 1) -> 0` but `sin(t)` has no limit) | bounded oscillation | `E16072`: no limit (a vanishing `s F` limit is a **false positive** here) |
| pole of `s F` at `s = 0` of order `m >= 1` (`F` has a pole of order `m + 1`) | `f ~ c t**m` | divergence (`m >= 1`) |
| branch point at `s = 0` (`F = 1/sqrt(s)`, `sqrt(s) -> 0`) | `f = 1/sqrt(pi t) -> 0` | **weak guard** below |

**Weak guard (Abelian direction, 750-752, 991-995).** *If* `lim_(t->inf) f(t) = L` exists (or the Cesaro mean does, 751) *then* `lim_(s->0+) s F(s) = L`. The converse (existence of `f(inf)` from the transform behaviour) needs a **Tauberian condition**: `f` eventually monotone, `f >= 0` with regular variation (Hardy-Littlewood-Karamata, 993-995), or `t f'(t)` bounded. The engine uses the Abelian direction only when the existence of `f(inf)` is proved separately (monotone, `f' in L1`), and reports `L` then; it **never** reports existence from the transform alone. Tauberian recognition is a guard check, not a rewrite.

*Checked* (Example C): `F = (s + 2)/(s (s + 1)(s + 3))` has poles `0, -1, -3`, so `s F = (s + 2)/((s + 1)(s + 3))` is analytic on `Re s >= 0`; `lim_(s->0) s F = 2/3` (numerically `0.666667`) and the inverse `f(t) = 2/3 - e**(-t)/2 - e**(-3 t)/6` gives `f(30) = 0.666667`, `f(0) = 0` (initial value: relative degree `r = 2`, `lim s F = 0`: `lim_(s->inf) s F = 1e9 F(1e9) = 1.0e-9`). The failing guard: `F = 1/(s (s - 1))` gives `lim_(s->0) s F = -1` but `f(t) = e**(t) - 1` (`f(5) = 147.413`): the pole `s = 1` in the right half-plane forbids the theorem (`E16072` with certificate `pole = 1`, rule 749).

## 7.9 Solving linear ODEs, integro-differential equations, delay equations and PDEs in time

**Algorithm (rung 12, `Ode`).** For a request `P(D) y = g(t)` with initial conditions:

```
1. normalise: constant coefficients, order n, leading coefficient a_n != 0; initial conditions typed by side (7.6); convert to 0- by the jump relations if needed
2. transform every term with the derivative rule:  sum_k a_k (s**k Y - sum_(j<k) s**(k-1-j) y^(j)(0-)) = G(s)
3. solve algebraically:  Y(s) = (G(s) + I(s)) / P(s),   I(s) = sum_k a_k sum_(j<k) s**(k-1-j) y^(j)(0-)        # P(s) = sum a_k s**k
4. ROC of Y: Re s > max(Re roots of P, sigma_0(g)); causality: right-sided
5. invert through the inverse ladder (7.12): partial fractions on Y, residues, table; split the response into zero-input (initial-condition) and zero-state (forcing) parts
6. verify (8.4): substitute y back through the derivative GST (residual at n_points times), check the initial conditions, and compare with an independent numerical ODE integration
```

- **Resonance and beats** are table cases, recognised by repeated or near-equal poles: `y'' + w**2 y = cos(w t)`, zero state: `Y = s/(s**2 + w**2)**2`, `y = t sin(w t)/(2 w)` (ordinal 833); `w != w_0`: `y = (cos(w t) - cos(w_0 t))/(w_0**2 - w**2)` (835). *Checked*: `w = 3`, `t = 2`: `t sin(6)/6 = -0.0931385`; RK4 integration of the ODE (40000 steps) gives `-0.0931385`; fixed Talbot (M = 24) of `s/(s**2 + 9)**2` gives `-0.0931385` (differences below `5e-13`).
- **Systems** `x' = A x + B u`: `X = (s I - A)^(-1) (x(0-) + B U)`; the resolvent by Faddeev-LeVerrier in exact arithmetic (ordinal 926) or by the spectral decomposition; `e**(t A)` as the inverse (I912, I540-541, Cayley-Hamilton).
- **Integro-differential / Volterra**: `y = f + k * y -> Y = F/(1 - K)` (convolution theorem); Abel equation (89); the ROC is the intersection `ROC(F) intersect ROC(K)` shrunk to the right of the zeros of `1 - K`.
- **Delay equations**: `e**(-a*s)` in the characteristic function; the time solution by the **method of steps** (each interval of length `a` is an ODE with the previous piece as forcing) or by the residue series over the roots of the quasi-polynomial (Lambert W branches, 813-814). Stability: 7.11.
- **Fractional**: Caputo `C_D**alpha y = -lambda y`: `Y = y_0 s**(alpha-1)/(s**alpha + lambda)`, `y = y_0 E_alpha(-lambda t**alpha)` (812); the initial terms use the Caputo or Riemann-Liouville convention (86, 85, 811): a convention flag on the request.
- **PDE in time** (rung 13, `Pde`): transform in `t`, obtain an ODE in `x` with the boundary data as parameters (heat: `s U - u(x, 0) = k U_xx`, ordinal 90; wave: 91), solve it (decaying solution on a half line: `e**(-x sqrt(s/k))`), apply the boundary conditions, invert. The inverse is **branch-type** (7.15). *Checked*: `u_t = u_xx`, `x = 1`, `u(0, t) = 1`, `u(x, 0) = 0`: `U = e**(-x sqrt(s))/s`, `u = erfc(x/(2 sqrt(t)))`; at `t = 0.5` the closed form is `0.317311`, fixed Talbot (M = 32) of `U` gives `0.317311` (difference `1.4e-13`); flux problem `U = e**(-x sqrt(s))/s**(3/2)`: `0.166631` both ways (difference `2.6e-14`).
- **Distinct request roles**: the ODE / PDE *catalogs* ([`ode.md`](../../calculus/differential-equations/ode/ode.md), [`pde.md`](../../calculus/differential-equations/pde/pde.md)) own the classification of the equation; the LST owns the Laplace route (rung 12-13) and returns a solution **with its ROC and its stamp**. A non-constant-coefficient equation is reduced only for **polynomial coefficients** (`t**m y -> (-1)**m d**m/ds**m Y`, ordinal I538), else it is not a Laplace problem (`E16071`).

## 7.10 Control: transfer functions, stability, responses, state space

**Normal form.** A transfer function is `G(s) = N(s)/D(s) * e**(-s*T)` with `N, D` polynomials over the coefficient field (rational / `$param` symbolic / float), `T >= 0`. The planner (rung 14, `Transfer`) canonicalises by exact gcd, records **poles, zeros, relative degree, DC gain** and the stability class. Algebra on the tree: series `G1 G2`, parallel `G1 + G2`, feedback `G/(1 + G H)`, sensitivity `S = 1/(1 + L)`, `T = L/(1 + L)`, `S + T = 1` (903), unity feedback `T = C G/(1 + C G)` (913); each is a rational function in `s` closed under these operations and **re-cancelled** after each (a cancelled pole-zero pair is an *uncontrollable or unobservable mode*, flagged: 892 of the inverse catalog, 929 minimal realisation).

**Stability** (`Stability` request, ordinals 889-897): BIBO stable iff all poles of the **cancelled** `G` lie in the open left half-plane; internal stability: `Re lambda_i(A) < 0` (890); marginal: simple poles on the axis, none in the right half-plane (891). The decision is **exact**:

- **Routh-Hurwitz in exact rational arithmetic** (`ExactRing`): the Routh array of `D(s) = sum a_k s**(n-k)` (895); the number of sign changes in the first column equals the number of roots in the open right half-plane; low-order closed forms: quadratic `a_1, a_0 > 0` (892), cubic `a_2 a_1 > a_0` (893), quartic (894); Hurwitz determinants (896); necessary condition of same-sign coefficients (897). A **zero in the first column** is handled by the epsilon method with exact symbolic `epsilon`, and a **zero row** gives the auxiliary polynomial (imaginary-axis roots, marginal case); parametric coefficients give **inequality sets** (the solve peer), not a single verdict.
- *Checked*: `D(s) = s**4 + 2 s**3 + 3 s**2 + 4 s + 5`: first column `1, 2, 1, -6, 5` (rows computed exactly), **two** sign changes, hence two roots in the right half-plane; Durand-Kerner roots `0.287815 +- 1.416093 i` and `-1.287815 +- 0.857897 i` (two with positive real part). A Hurwitz cubic `s**3 + 4 s**2 + 6 s + 4` (`4*6 > 4`) has roots `-2` and `-1 +- i` (all real parts negative).
- Non-rational `G`: delay systems (7.11), `Pade` replacement only on request, with the error recorded; irrational (`sqrt(s)`, `s**alpha`) systems: stability by the argument principle / pole of the principal branch on the sheet (hand-off to the residue engine), never by Routh.

**Responses.** Impulse `L^(-1){G}`, step `L^(-1){G/s}` (ROC `Re s > max(0, ...)`), arbitrary input `G U`: first order `G = K/(tau s + 1)`: `y = K (1 - e**(-t/tau))`, 10-90 % rise `tau ln 9` (914); second order `w_n**2/(s**2 + 2 zeta w_n s + w_n**2)`, `0 < zeta < 1`: overshoot `e**(-pi zeta/sqrt(1 - zeta**2))`, peak time `pi/w_d` (915); resonant peak `1/(2 zeta sqrt(1 - zeta**2))` (916); the dominant-pole rule (917) is a heuristic recorded as `Approximate`, never as a stamped result. `s = i*w` evaluation (Bode, Nyquist, margins 898-902, `H_2` and `H_inf` norms 933-934) is the **Fourier-link** (7.7 guard) and **numeric root-finding on `G(i*w)`** (solve peer): no closed form is claimed for margins unless the equation has one.

**State space** (`ss(A, B, C, D)`): `G = C (s I - A)^(-1) B + D` (84, 924); Markov parameters `C A**k B` (924); controllability / observability ranks via the matrix peer (927-928), minimal realisation (929), Ackermann (930), Lyapunov (931), Gramians (932), LQR / Kalman-Bucy Riccati (935-936): the LST **recognises and routes**; solving Riccati / Lyapunov equations is the matrix engine's. *Checked*: `A = [[0, 1], [-2, -3]]`, `B = (0, 1)^T`, `C = (1, 0)`: `G = 1/(s**2 + 3 s + 2)`, impulse response `e**(-t) - e**(-2 t)`; at `t = 1`: `0.232544` (exponential series of `e**(t A)`, entry (0, 1): `0.232544`).

**Time-domain and discretisation.** Discretisation maps (ZOH `(1 - e**(-s T))/s`, Tustin `s = (2/T)(z - 1)/(z + 1)`, impulse invariance `z = e**(s T)`, matched Z: 1015-1019) are **sibling hand-offs** to the Z engine (10.8) with the pole map `z = e**(p T)` (770); the Tustin map sends the open left half-plane **into** the unit disc (*checked*: `s = -1 + 2 i`, `T = 0.5` gives `abs(z) = 0.6695 < 1`).

## 7.11 Time delay, Pade approximation, periodic functions and combs

**Delay** (rung 3): `L{f(t - a) H(t - a)} = e**(-a*s) F(s)` with `a >= 0` (2, 106); the ROC is **unchanged** (`e**(-a*s)` is entire); on the inverse side `e**(-a*s) F(s)` gives `f(t - a) H(t - a)`: **zero for `t < a`** (I531, I537), so the Bromwich closing contour switches at `t = a` (7.13). An **advance** `e**(+a*s)` has no inverse function (`F` does not tend to zero as `Re s -> +inf`, ordinal I495: `1, s, e**s, sqrt(s)` are not transforms): `E16072`. A pure delay `G = e**(-s T)` has `abs(G(i w)) = 1` and phase `-w T` (918).

**Pade** (919-921): `e**(-x) ~ (1 - x/2)/(1 + x/2)` (error `O(x**3)`) and the second-order `(1 - x/2 + x**2/12)/(1 + x/2 + x**2/12)`, the `[n/n]` form `sum (-1)**k c_k x**k / sum c_k x**k`. *Checked*: `x = s T = 0.5`: `e**(-0.5) = 0.606531`, first order `0.600000` (error `6.5e-3`), second order `0.606557` (error `2.7e-5`). A Pade replacement changes the ROC and the stability margin (a right-half-plane **zero**, non-minimum-phase behaviour) and is applied only on request; the result records `Approximate` with the order, never `Symbolic`.

**Delay-equation stability.** `y' = -b y(t - a)`: characteristic `s + b e**(-a*s) = 0`, roots `s_k = W_k(-a b)/a` (Lambert W branches, 813); asymptotically stable iff `a b < pi/2` (815, Hayes). *Checked* (Newton from a grid of starting points, `a = 1`): rightmost root real part `-0.032784` at `b = 1.5`, `-1e-16` (on the axis, at `+- 1.570796 i`) at `b = pi/2`, `+0.013114` at `b = 1.6`. The plan returns the **boundary value** and the stability verdict; the root list is a `Series` of residues for the time solution.

**Periodic functions** (rung 8): for period `T > 0`, `L{f}(s) = (1/(1 - e**(-s*T))) integral(0..T) f(t) e**(-s*t) dt` (14), ROC `Re s > 0` (`Re s > sigma_0` for exponentially bounded); antiperiodic `f(t + T) = -f(t)`: factor `1/(1 + e**(-s*T))` (805); a window `g` supported on `[0, T]` periodically extended: `G(s)/(1 - e**(-s*T))` (806); `e**(-a*t) f`: `s -> s + a` (807); an antiderivative of a zero-mean periodic function is periodic (808). The poles `s = 2*pi*i*k/T` lie **on the imaginary axis**, so the final-value guard (7.8) fails for periodic inputs (ROC tight, `Re s > 0`). *Checked*: the square wave of period `T = 2` (`+1` on `[0, 1)`, `-1` on `[1, 2)`) at `s = 1.3`: the periodic formula gives `0.439746`, the closed form `tanh(s T/4)/s = 0.439746`, and the term-wise series of delayed steps `sum (+-1)(e**(-s k T/2) - e**(-s (k+1) T/2))/s` gives `0.439746` (agreement `1e-16`). Combs `sum delta(t - n T)` (817-821): 7.6.

## 7.12 The inversion ladder: table, properties, division, partial fractions, residues, contours, series, numerics, regularisation

The inverse request `ilaplace(F, s, t)` carries `F`, the ROC (or the default of 7.7), the sidedness and the wish. Rungs, in order (`Reorderable` per 7.1):

1. **Table inverse**: native inverse PHF, then the reverse index (6.9), **ROC-aware** (a hit must contain the request ROC).
2. **Property-based inverse**: mirrored rules I:P01.C01 (0-17): `L^(-1){F(s - a)} = e**(a t) f`, `L^(-1){e**(-a s) F} = f(t - a) H(t - a)`, `L^(-1){F(a s)} = f(t/a)/a`, `L^(-1){s F - f(0-)} = f'`, `L^(-1){F/s} = integral f`, `L^(-1){F^(n)} = (-t)**n f`, `L^(-1){integral(s..inf) F} = f/t`, `L^(-1){F G} = f * g`, `L^(-1){F(a s + b)} = (1/a) e**(-b t/a) f(t/a)` (894).
3. **Improper part**: polynomial division `F = P(s) + R(s)/Q(s)`: `P(s) = sum c_k s**k` gives `sum c_k delta^(k)(t)` (14, 496, 904, 907-908: `s**2/(s + a) -> delta'(t) - a delta(t) + a**2 e**(-a t) H(t)`); type `Distribution`, `Impulsive` flag. *Checked*: `a = 2`, `s = 3`: `s**2/(s + a) = 1.8` and the transform of the three terms `s - a + a**2/(s + a) = 3 - 2 + 0.8 = 1.8`.
4. **Partial fractions** (rung 15; PF peer, 10.4): rational proper `R/Q` over the splitting field: simple real pole `A/(s - r) -> A e**(r t) H(t)` (11), repeated `A/(s - r)**m -> A t**(m-1) e**(r t)/(m-1)! H(t)` (12, 508), complex conjugate pair `(B s + C)/((s + a)**2 + w**2) -> e**(-a t)(B cos(w t) + ((C - a B)/w) sin(w t)) H(t)` (13, 512), repeated quadratic factor (513); Heaviside cover-up `A_k = P(s_k)/Q'(s_k)` (505-507, zero root 506). For a **two-sided** `B(s)` the poles left of the strip give right-sided terms and poles right of the strip left-sided terms (498-499).
5. **Residues / Bromwich** (rung 16, 7.13): meromorphic `F` with finitely many poles not rational (delay factors, trigonometric / hyperbolic in `s`) or infinitely many poles (530: `1/(s cosh(a sqrt(s)))`).
6. **Branch cut / Hankel / Stieltjes / series** (rung 17, 7.15): `Qs` class.
7. **Series inversion** (516-517): `F = sum a_n/s**(n+1)` for `abs(s) > R` gives `sum a_n t**n/n!` (entire `f`); fractional powers `sum a_n s**(-nu_n)` give `sum a_n t**(nu_n - 1)/Gamma(nu_n)`; asymptotic correspondence `s -> inf` to `t -> 0` and `s -> 0` to `t -> inf` (518-520) are **asymptotic statements** (7.8), never closed forms.
8. **Numerical inversion** (rung 20, 7.14): any `F` that is an evaluable program in its ROC.
9. **Ill-posed inverse problems** (`ILL`, 26 leaves, 861-886): the map `f -> L{f}` is injective but **not boundedly invertible** (Hadamard, 861: `f_n(t) = sin(n t)` has transform `n/(s**2 + n**2)` of sup norm `1/n -> 0` while `f_n` keeps norm `1`, so arbitrarily small data errors give arbitrarily large errors in `f`); data on a finite interval `s in [s_1, s_2]` with noise are inverted by **regularised estimators**: Tikhonov (864-865), truncated SVD (866), discrepancy-principle / L-curve / GCV parameter choice (867-868), maximum entropy (869), exponential-sum fitting with its Hausdorff-moment conditioning (870, 881). The result type is `Function` with `Float` exactness, stamp `Quadrature` plus residual norm, **never** `RoundTrip`, and the regulariser, `lambda` and residual travel with the result. **Completely monotone recognition** (F774-778, 874-877): a Bernstein-Widder test (`(-1)**n F^(n)(s) >= 0` on a grid of real `s`, a necessary check) proves the inverse is a **positive measure / non-negative function** `f(t) = integral e**(-x t) mu(dx)` (Stieltjes inversion, 526), which licenses positivity-preserving numerics and Stehfest (7.14).

**Existence conditions on `F`** (495, F737): `F(s) -> 0` as `Re s -> +inf` unless `F` has a `delta` part (then the polynomial part is split first, step 3); `F = 1, s, e**s, sqrt(s)` are not Laplace transforms of functions and are `E16072` unless the request allows distributions (`1 <-> delta`, `s <-> delta'`; `e**s` and `sqrt(s)` stay non-transforms).

## 7.13 Bromwich contour with the residue engine

**Bromwich theorem** (491): for `f` of exponential order `sigma_0`, locally of bounded variation, `(f(t+) + f(t-))/2 = (1/(2*pi*i)) lim_(T->inf) integral(c - i T..c + i T) F(s) e**(s t) ds` for every `c > sigma_0` (independent of `c`, 492); absolute convergence of the integral needs `integral abs(F(c + i w)) dw < inf` (493); `F = O(1/abs(s))` gives conditional convergence and the midpoint at jumps (494, 855). **The abscissa `c` is chosen by the planner** strictly right of every singularity: `c > sigma_a` (a margin `c_margin`, default `1` or `sigma_a + ln(1/eps)/(2 T)` for Fourier-series methods, 849).

**Closing the contour.** For `t > 0` close to the **left** (the factor `e**(s t)` decays) when `F -> 0` uniformly on the left arcs `C_R` (Jordan lemma conditions, 500-501): `deg Q >= deg P + 1` for rational `F`; the arc bound is `(pi/t) max abs(F)`. Then

```
f(t) = H(t) * sum_(poles s_k of F) Res[ F(s) e**(s*t), s_k ]           (all poles; the unilateral inverse is zero for t < 0, 497)
Res at a simple pole:   lim (s - s_k) F(s) e**(s_k t)                       (503)
Res at a pole of order m:  (1/(m-1)!) lim d**(m-1)/ds**(m-1) [ (s - s_k)**m F(s) e**(s t) ]      (504, 891)
```

Entire exponentials `e**(-a s)` in `F` (`a > 0`): the left-arc estimate holds only for `t > a`; for `t < a` the integral is closed to the **right** and gives `0` (502, 531). *Checked*: `F = 1/((s + 1)(s + 3))`, `t = 1`: residues `e**(-1)/2` at `s = -1` and `-e**(-3)/2` at `s = -3`, `f(1) = (e**(-1) - e**(-3))/2 = 0.159046` (cover-up `A_1 = 1/(s + 3)|_(s=-1) = 1/2`, `A_2 = 1/(s + 1)|_(s=-3) = -1/2`). The poles of `F(s) e**(s t)` do **not** depend on `t` (the exponential is entire), so **one residue request** per pole class returns `residue_expr` with `t` symbolic (10.3), the planner assembles `f(t)` per regime (`t < a`, `t > a`).

**Infinitely many poles** (530, 899): the residue sum is a `Series` result, convergent for `t > 0` (e.g. `1/(s cosh(a sqrt(s)))`: poles `s_k = -((2k+1) pi/(2a))**2`); `1/cosh(s)` and `1/sinh(s)` invert to combs `2 sum (-1)**n delta(t - (2n+1))` (899) — distributions, not functions. **Poles on the imaginary axis** are legal for `c > 0` (oscillation, 887-888); **essential singularities** (527-529: `e**(a/s) -> delta(t) + sqrt(a/t) I_1(2 sqrt(a t))`, `e**(-a/s) -> delta(t) - sqrt(a/t) J_1(2 sqrt(a t))`) are table / series results; `F = e**(-a sqrt(s))` is **not** closeable on the left arc (529) and goes to 7.15. Mittag-Leffler form (532): `s**(alpha-1)/(s**alpha + a)` for `0 < alpha < 2` with the residue / branch-cut sum.

## 7.14 Numerical inversion: method choice, parameters, precision requirements

Reached when no closed form exists, the wish is `Numeric`, or the cost model prefers it. The ladder selects the **method class, the parameters and the working precision**; the **concrete rule** (nodes, weights, error terms) is owned by the functional-approximation tree (10.7). Method families (`LstInvMethod`) and what the planner knows about each (*checked* numbers are for `f = e**(-t)` at `t = 1` unless stated; `exact = 0.36787944117144`):

| Method | Evaluations of `F` per `t` | Requires | Accuracy and **precision need** | Chosen when |
| :--- | :--- | :--- | :--- | :--- |
| **Stehfest / Gaver-Stehfest** (829-833) | `N` **real** (`N` even) | real-axis values only; smooth, non-oscillatory, ideally monotone `f` | weights alternate in sign with `max abs(V_k) ~ 10**(0.6 N)` (*computed*: `N = 12`: `8.0e6`; `16`: `3.6e9`; `20`: `1.7e12`; `24`: `7.9e14`; `32`: `1.9e20`), so **`digits_work >= digits_target + ceil(0.6 N)`**. *Checked*: in double precision the error is `7.2e-4` (`N = 8`), `1.0e-5` (12), `7.5e-8` (16) and then **grows** (`1.5e-5` at 20, `2.3e-3` at 24, `2.7e3` at 32), while the same weights in 60-digit arithmetic give `3.5e-10` (20), `2.0e-12` (24), `1.1e-16` (32): the useful double-precision range is `N ~ 10..16` (832). Oscillatory `f` fails: `sin(t)`, `N = 12`, `t = 3` gives `0.03203` versus `0.14112` (831) | `F` real-valued on the real axis, smooth monotone or completely monotone `f` (7.12), no complex evaluation available |
| **Gaver functionals** `f_n` (828) | `n + 1` real, `O(1/n)` | as Stehfest | slow: error `1.3e-2` at `n = 15` | only as the base of an acceleration |
| **Gaver-Wynn-rho** (GWR; Gaver sequence accelerated by Wynn's rho algorithm, even levels) | `2 M` real, extended precision | real-axis values, smooth `f`; **arbitrary-precision arithmetic** | **`digits_work = ceil(2.1 M) + 10`** (*checked*: `M = 9, 11, 13, 15` with `28, 33, 37, 41` digits give errors `7.7e-11, 5.6e-13, 4.3e-15, 5.6e-17`, equal to the 60-digit results; with 16-digit arithmetic the error stalls at `9.7e-9` (M = 9), `6.2e-8` (13), `1.3e-6` (15)); oscillatory `sin(t)`, `t = 3`, `M = 13`: error `2.8e-6` (worse than the contour methods) | real-axis-only `F` with a high-precision evaluator; the target needs more digits than Stehfest can deliver in the available precision |
| **Fixed Talbot** (834-838, Abate-Valko form: `r = 2M/(5 t)`) | `M` **complex**, one half-weight real | `F` analytic outside a neighbourhood of the negative real axis **and the analytic continuation of `F` to the left half-plane along the contour is the branch of the original `F`** (guard below) | about `0.6 M` digits until the double floor: *checked* `sin(t)` at `t = 3`: `M = 8`: `2.4e-4`; `16`: `4.2e-12`; `24`: `3.0e-13`; `32`: `6.5e-12`; `48`: `6.7e-10` (rounding): **optimum `M ~ 16..24` in double**; high digits need extended-precision complex arithmetic (`digits_work >= digits_target + 0.4 M`, planning heuristic) | `F` with poles / branch cuts on the negative axis, or complex poles enclosed by the contour; best accuracy per evaluation |
| **Deformed Talbot / Hankel contours** (838, 848) | `M` complex | as Talbot, free contour parameters | quadrature of the Bromwich integral on a parabola / hyperbola | `F` with a branch cut and a known singularity position |
| **Zakian** (weights from a rational (Pade-type) approximation of `e**z`) | `N` complex (conjugate pairs) | `F` analytic, `f` smooth; **not in the catalog**: constants from the functional-approximation tree | order-dependent; no digit law is asserted here (not checked) | fixed small `N` when complex values are available and a precomputed constant table exists |
| **Euler / Abate-Whitt** (841-843: Fourier series with `A = 18.4`, `n = 15`, `m = 11`, Euler summation) | **27 complex** (`n + m + 1`), only `Re F` on the vertical line `Re s = A/(2 t)` | **no analytic continuation needed**; works for oscillatory `f` and for `F` with singularities anywhere left of the line | *checked*: `e**(-t)`, `t = 1`: `3.4e-9`; `sin t`, `t = 3`: `3.5e-9`; `J_0(5)` (principal-branch `1/sqrt(s**2 + 1)`): `5.2e-9` (about `8` digits: `e**(-A)`) | oscillatory `f`, `F` with unknown continuation, discontinuous `f` (midpoint, 855), default for general `F` |
| **Dubner-Abate / Crump / de Hoog** (839-840, 844-845) | Fourier series `F(c + i k pi/T)`; de Hoog `2 M + 1` complex **shared over all `t in (0, 2 T)`** | as Euler; de Hoog adds quotient-difference / epsilon acceleration | aliasing error `sum e**(-2 k c T) f(2 k T + t)`; `c = sigma_0 + ln(1/eps)/(2 T)` (849) | **many time points** in one window |
| **Weeks / Laguerre spectral** (846-847, 858) | `~ 2 N` complex on a circle, then a Laguerre sum | `f` smooth, `sigma > sigma_0`, parameter `b` | parameter-sensitive; spectral convergence for analytic `f` | smooth `f` on long ranges; rarely first |
| **Post-Widder** (15, 824-827) | high-order derivatives `F^(k)` | exact (symbolic / multiprecision) derivatives | `O(1/k)` error, **only in exact arithmetic** (827) | never numerically; used for the *proof of uniqueness* (16) and with Salzer extrapolation (826) |
| **Pade inversion, Prony / exponential-sum fit** (859-860, F1020-1021) | rational / sum-of-exponentials model of `F` | smooth data | model-dependent | measured or sampled `F` (then PF hand-off, 7.12) |

**Branch discipline guard (Talbot and any contour deforming into `Re s < 0`).** The program for `F` must be analytic on the **whole** contour with the same branch as in its right-half-plane definition. A library `sqrt` with a cut along `s**2 + 1 < 0` (the imaginary axis for `abs(Im s) > 1`) is **not** that branch: *checked* for `F = 1/sqrt(s**2 + 1)` (inverse `J_0(t)`), `t = 5`, `M = 32`: the principal-branch program gives error **`4.0e-3`**, the segment-cut form `1/(s sqrt(1 + 1/s**2))` (cut on `[-i, i]`) gives **`1.3e-11`**. The planner (i) asks the ROC / singular-set analysis for the cut placement, (ii) tests continuity of `F` along the contour nodes and the symmetry `F(conj s) = conj F(s)` (two evaluations with `M` and `M + 4` must agree to the target, ordinal 856), and (iii) if continuation is **not certified**, selects a vertical-line method (Euler, de Hoog) instead — which needs no continuation and gave `5.2e-9` on the same `J_0`.

**Parameter and precision derivation** (all deterministic, from the target `digits_target = ceil(-log10(tol))`): Stehfest `N` = the smallest even integer with expected accuracy `>= target` from the table, subject to `digits_work = target + ceil(0.6 N) <= inv_digits_max`; GWR `M` and `digits_work = ceil(2.1 M) + 10`; Talbot `M = ceil(target/0.6)` (capped by the double floor unless extended precision is allowed); Euler `A = digits_target * ln(10)` (`A = 18.4` for 8 digits), `c = A/(2 t)`; the Bromwich abscissa `c > sigma_a` always. A plan whose `digits_work` exceeds `inv_digits_max` is `E16077`; one whose `digits_work` exceeds the available arithmetic (`F` evaluator in double only) is **re-planned** to a method with a smaller requirement, or fails with `E16075` in `strict` mode. The plan records `InvPlanInfo` (3.1): method, parameters, `c`, `digits_work`, evaluations, `err_bound` (`err_is_rigorous = 0` unless a proved estimate exists), `two_method_ok`.

**Independent verification.** A **second method of a different family** (real-axis versus contour versus Fourier-series) is run at `n_points` time points and must agree within `tol_stamp` (the numeric-inversion stamp, 8.4); error estimation by two parameter sets (856). Discontinuities: Fourier-series methods converge to the midpoint `(f(t0+) + f(t0-))/2` (855), reported with the `Midpoint` flag; vector / matrix `F` are inverted entrywise (857) unless the resolvent form gives `e**(t A)` exactly.

## 7.15 Fractional and irrational transforms: branch cuts, Hankel contours, Mittag-Leffler

Irrational `F` (`sqrt(s)`, `s**alpha`, `ln(s)`, `e**(-a sqrt(s))`, `K_nu(sqrt(s))`) has a **branch cut on `(-inf, 0]`**; the Bromwich line is deformed into a Hankel contour wrapping the cut (521-522, container: `TalbotBromwich`). With `F(conj s) = conj F(s)` the real form is

```
f(t) = (1/pi) integral(0..inf) e**(-r t) Im[ F(r e**(-i*pi)) ] dr  + (contributions of poles and of a small circle around 0)        (523)
```

Examples: `F = 1/sqrt(s)`: `F(r e**(-i pi)) = i/sqrt(r)`, `f = (1/pi) integral e**(-r t) r**(-1/2) dr = Gamma(1/2)/(pi sqrt(t)) = 1/sqrt(pi t)` (524, exact); `F = ln(s)/s` (525); `F = e**(-a sqrt(s))`: `F(r e**(-i pi)) = e**(i a sqrt(r))`, `f = (1/pi) integral e**(-r t) sin(a sqrt(r)) dr = a e**(-a**2/(4 t))/(2 sqrt(pi) t**(3/2))`. *Checked* (`a = 1`, `t = 1`): the cut integral by Simpson `0.2196956` (end-point `sqrt(r)` error `5e-8`), the closed form `0.21969564473`, and fixed Talbot (`M = 32`) `0.21969564474` (difference `6.7e-12`; the cut is on the negative axis, so Talbot is admissible). Fractional power `s**(-alpha)` gives `t**(alpha - 1)/Gamma(alpha)` (68, F809); `s**alpha` gives `t**(-alpha-1)/Gamma(-alpha)` **in the sense of distributions / finite parts** (901); `(s + a)**(-mu) (s + b)**(-nu)` a confluent-hypergeometric kernel (902); `1/(s**alpha + a)`: `t**(alpha-1) E_(alpha, alpha)(-a t**alpha)` (880); `e**(-t s**alpha)` the one-sided stable density, `(1/pi) sum_(k>=1) (-1)**(k+1) Gamma(alpha k + 1)/k! * sin(pi alpha k)/x**(alpha k + 1)` (879); `F(sqrt(s))` from `F(p) = integral e**(-p u) phi(u) du` (895). The planner chooses between **the series (small / large `t`), the cut integral (hand-off to the IST, 10.2) and Talbot** by the cost model; the result type is `Function`, with the ROC `Re s > 0` and the impulsive part empty unless `F` has a polynomial part.

## 7.16 Special families: probability, Tauberian and asymptotic, Stieltjes, Borel and the sibling links

- **Probability and queues** (`Stochastic`, F:P09.C03, ordinals 967-990, with 782-786): `E[e**(-s X)]` of sums of independent variables is a **product**, a random sum `S = X_1 + ... + X_N` has `P_N(phi(s))` (786), a mixture is a weighted sum (980); busy-period and Pollaczek-Khinchine transforms (972-976) are algebraic / fixed-point equations in `s`; inversion of rational LSTs (matrix-exponential class, 979) by 7.12. *Checked*: M/M/1 with `lambda = 1`, `mu = 2`: `W_q*(s) = (1 - rho)(s + mu)/(s + mu - lambda)`, `rho = 0.5`; division gives `(1 - rho) + (1 - rho) lambda/(s + mu - lambda)`, i.e. a mass `1 - rho = 0.5` at `0` plus `0.5 e**(-t)`; at `s = 0.8` both forms give `0.777778`. Cauchy has no two-sided transform (986); lognormal has none for `Re s < 0` (987).
- **Abelian / Tauberian and Watson** (991-1011): asymptotic correspondences; recorded as `Asymptotic` results with the order, and used by the value-theorem guard (7.8) and by the inversion-method selection (small-`t` / large-`t` series, 518-520). **Disambiguation entries** (1006-1010, 990, 1041: Laplace's method, Laplace approximation, Laplace smoothing / operator / kernel / mechanism, the Laplace distribution) are **not** transform rules: the binding table (6.7) marks them `BRG` so that they are never matched to a transform pattern.
- **Stieltjes / Borel / Hankel / Mellin links** (762-768): `S{f} = L{L{f}}` (766), `M{f}(z) = B{f(e**(-x))}(z)` (762), `integral s**(z-1) F(s) ds = Gamma(z) integral t**(-z) f(t) dt` (764), Borel summation (768); these are **sibling hand-offs** (10.8) with the ROC translated to the Mellin strip.
- **Bernstein / completely monotone / Stieltjes functions** (774-780): recognition used by 7.12 rung 9; `1/phi` of a Bernstein function is completely monotone (I876), `e**(-t phi)` a subordinator transition law (I878).
- **State-space sequence models and ML bridges** (1022-1038): `H(s) = C (s I - A)^(-1) B`, diagonal kernels `sum C_n B_n e**(lambda_n t)`, ZOH / bilinear discretisation (1024-1025), HiPPO matrices, linear recurrent units: **LTI classes** (11.1); a learned kernel is an `Opaque` signal unless a summary exists.

## 7.17 Forward numeric fallback ladder with error control

| Level | Method | Chosen when | Error control |
| :-: | :--- | :--- | :--- |
| N0 | closed form evaluated | exists | exact (stamp inherited) |
| N1 | **Gauss-Laguerre**: `L{f}(s) = (1/s) integral(0..inf) f(u/s) e**(-u) du` with an `n`-point rule (1012) | smooth, non-oscillatory `f` of moderate growth | exact for polynomial `f` of degree `<= 2 n - 1` (*checked*: `n = 2`, `f = t**3`, `s = 2`: `0.375000` versus `3!/s**4 = 0.375`); otherwise a comparison of `n` and `n + 4` |
| N2 | **adaptive Gauss-Kronrod** of `integral f e**(-s t) dt` truncated at `T` | few `s`, mild singularities | tail bound `integral(T..inf) <= M e**(-(Re s - sigma_0) T)/(Re s - sigma_0)` from the exponential order; local `abs(K - G)` |
| N3 | **imaginary-axis trapezoid** `L{f}(sigma + i w)` (1013): Fourier-type evaluation | many `w` on one vertical line | aliasing + truncation; the FST numerics (N1, N3 of FST 7.14) |
| N4 | **piecewise-constant / sampled-data** model (1014-1016) | data given as samples `f_k` | exact for the model; the modelling error is recorded |
| N5 | **Prony / exponential-sum fit**, moment matching (1020-1021) | sums of exponentials from data | fit residual and conditioning (870) |
| N6 | **regularised** (Tikhonov, truncated SVD) | `ILL` requests | residual norm and the stated `lambda`; never rigorous |

Numeric results are stamped `Quadrature`, carry `err_bound`, and `err_is_rigorous = 0` unless a proved estimate exists. A **second method of a different family** independently verifies every numeric result at the target tolerance.

---

# 8. COMPOSITION, CONVENTIONS, REGIONS & VERIFICATION

## 8.1 Result composition over the tree

| Combinator | Value / form | Convention | Type / space | ROC and causality | Exactness |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `c * f` | `c * F` | same | same | same | same |
| `f + g`, `f - g` | `F +- G` | **converted to one** (the request's, 7.2) | type join (`Function` + `Distribution` = `Distribution`); space = the one proven for the **sum** | **intersection** (`tight = 0` unless 7.7 shows no cancellation); empty two-sided intersection is `E16072` | weakest of the terms |
| delay / advance | `e**(-a*s) F` / 788 form | same | same | unchanged; support start `t0 + a` | same |
| s-shift, modulation | 7.3 formulas | same | same | shifted by `Re a` (modulation: by `0` or `+- Re a`) | same |
| scaling / reversal | `F(s/a)/a`, `F(-s)` | same | same | scaled / reflected; `side` swaps under reversal | same |
| derivative `g^(n)` | `s**n G - sum ...` | same, **side-aware** | impulsive part may appear (`Distribution`) | `>=` that of `g` | same |
| weight `t**n g`, division `g/t` | `(-1)**n G^(n)`, `integral(s..inf) G` | same | space preserved | unchanged | same |
| running integral | `G/s` | same | space preserved | `Re s > max(sigma, 0)` | same |
| convolution `g * h` | `G H` | same | causal distributions: always defined (7.6) | intersection; support start = sum of starts | `Symbolic` if the product is a row |
| product `g h` | complex convolution | same | exponential order adds | **Minkowski sum** of strips (7.7) | `Symbolic` only if a closed row exists |
| periodization | `1/(1 - e**(-s T)) * G_1` | same | `Series` poles on `Re s = 0` | `Re s > 0` (tight) | `Symbolic` |
| inverse of `F` | table / rule / residues / contour / numeric (7.12) | same | `Function` a.e. + `Midpoint` flag at jumps, `Distribution` for the impulsive part | support `[t0, inf)` for a right half-plane ROC; two-sided by the strip | `Symbolic`, `Float` or `HighPrecision` |
| ODE solution | `Y = (G + I)/P` inverted | same | `Function` (+ impulsive part for impulsive forcing) | `Re s > max(Re roots of P, sigma_0(g))` | `Symbolic` (rational), else per inversion |

## 8.2 Regions, supports, analyticity, causality

Every result carries a **`LapRoc`** (the region), the `side` (right-sided / left-sided / two-sided / finite duration), the support start `t0`, the singular set (poles, branch points, essential singularities of `F`) and `value_guard` bits. Sources of excluded points: **poles of `F`** (the ROC boundary is the rightmost pole for right-sided `f`), branch cuts, leaf ROC guards, delay windows (the inverse is zero for `t < a`). A request that **evaluates at an excluded point** (`F(s)` at a pole, a `Distribution` at its impulse time) is not evaluated: the emitter returns the regular part and the singular set, or raises `E16075` in `strict` mode. Inverse results carry the **time support** deduced from the ROC side (`Re s > c`: right-sided, zero before `t0`) and the `Midpoint` flag at jumps.

## 8.3 Convention policy

| Policy | Meaning | Default for |
| :--- | :--- | :--- |
| `Requested` | the result is rewritten in the request's `LapConvention` by 7.2 (no sidedness or label left implicit) | all symbolic requests |
| `Native` | the result keeps the convention of the matched catalog row and records it | numeric requests where conversion is a pure rescaling (`LstConfig.native_ok = 1`) |
| `Conservative` | the **sidedness is raised to the stronger one** (`Uni0m` over `Uni0p`) so that no impulse at the origin is lost | initial-value problems, control (state at `0-`), stamps |

The catalog texts carry sidedness tags (`(causal, a > 0)`, `bilateral`, `f(0-)`, `f(0+)`); the engine **strips** the tag from the leaf program at instantiation and re-attaches the request's label. A plan whose operands were converted records every conversion `(leaf, from, to)` in the trail; `E16074` when a conversion is not defined.

## 8.4 `[TEC]` Verification stamps (soundness contract) — Laplace instantiation

**Contract:** a result leaves Stage E only with a stamp other than `Unverified` (FST 8.4).

| Stamp | How it is earned (Laplace) | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with all guards **and the ROC guard** satisfied, constants bound, convention converted by 7.2 | catalog trust (the catalog itself is checked back by the build-time test 18.4) |
| `RoundTrip` | forward result inverted by the **inverse ladder through a different rule set** (mirrored property rules of I:P01.C01 and the mirror of the *core* row, never the reverse-index entry used to derive it) and compared after canonicalisation (a.e., `Midpoint` at jumps); or an inverse result **transformed back by quadrature** of the defining integral at `n_points` deterministic `s_j` **inside the ROC** (real `s_j` near `sigma_a`, plus complex `s_j` on one vertical line); the check **fails if any `s_j` lies outside the ROC claimed** | proof or numeric proof on the region |
| `Parseval` (Plancherel form) | for weighted-`L2` results: `integral abs(f)**2 e**(-2 sigma t) dt` versus `(1/(2*pi)) integral abs(F(sigma + i w))**2 dw` at a `sigma > sigma_a` (7.7) | catches wrong scale factors and wrong ROC abscissa |
| `Pairing` | `L{u}(s) = <u, e**(-s t)>` at deterministic real `s_j` plus an odd-derivative probe (7.6) | the stamp for `Distribution` results |
| `Quadrature` | the defining integral at `n_points` values of `s` by an independent quadrature (G7-K15, Gauss-Laguerre) at the same tolerance; **also the numeric-inversion stamp**: two inversions by methods of **different families** agree to `tol_stamp`, with the second-parameter-set error estimate (7.14) | value correct to `err_bound` |
| `Symmetry` | `F(conj s) = conj F(s)` iff `f` real; causal signal has `F` analytic in the right half-plane and `F -> 0` as `Re s -> +inf` (no `delta`); completely monotone `F` has non-negative derivatives of alternating sign on a real grid; ROC / pole consistency (rightmost pole = `sigma_a` for non-negative `f`) | cheap necessary condition; **never sufficient alone** |
| `ProvenNone` | `E16072` case with the cited reason (divergent order, empty ROC, undefined product, guard certificate of 7.8) | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

**Forward / inverse consistency checks** (the round-trip contract of the two-root tree): (1) `L^(-1) L f = f` (a.e., `f H`; midpoint at jumps; for the unilateral operator on a two-sided input only `f H` is recovered, flagged `Truncated`); (2) `L L^(-1) F = F` on the ROC; (3) **idempotent conversion**: `A -> C -> A` returns the original text and impulsive weights; (4) **uniqueness**: two different `f` with equal `F` on a half-plane are equal a.e. (Lerch, 740) — a mismatch between two routes is a catalog defect; (5) **ROC consistency**: the ROC of the forward result equals the ROC required by the inverse leaf (the `reverse-key` guard of 6.9); (6) **mirror integrity** at build time: every `MIR` leaf equals the forward row with the sides swapped (390 of the 413 verbatim, 10 pipe-truncated and reported, 5.4); (7) **reverse-key uniqueness**: a reverse probe with several candidates gives equal results after conversion; (8) the Fourier specialisation `B{f}(i w)` equals the FST result when `0 in ROC` (10.8).

A **stamp failure** (round-trip mismatch beyond `tol_stamp`, Plancherel defect, pairing defect, two inversions disagreeing, a claimed ROC point failing the defining integral) discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16073` (never in a wrong answer). Stamp checks are independent per result and run as parallel tasks.

## 8.5 Branch-, sign- and ROC-sensitive identities

Identities valid only on a branch, a sidedness or a region are **guarded rewrites**: `sqrt(pi/s)`, `s**alpha`, `ln(s)` and `e**(-a sqrt(s))` take the **principal branch with the cut on `(-inf, 0]`** (guard `Re s > 0` or `s` off the cut; `branch = 1`); the segment-cut continuation of `sqrt(s**2 + a**2)` is a *different branch outside the right half-plane* (7.14); `e**(-a*s)` with `a < 0` (an advance) is not a unilateral transform; `H(0)` and every jump value are *almost-everywhere* conventions, with `1/2` the Bromwich midpoint; the same expression with a different **ROC** is a different signal (7.7); `delta(t)` is in `L_{0-}` but not in `L_{0+}` (7.6); `L{f(a t)}` with `a < 0` exists only in the bilateral sense; `ln(t)` carries `-(ln s + gamma_E)/s` (Euler-Mascheroni) and `1/t` has **no** transform (735); `t**p e**(-a t)` with non-integer `p` takes the principal `(s + a)**(p + 1)`. Two different closed forms of a transform (e.g. `1/(s*(s + a))` versus `(1/a)(1/s - 1/(s + a))`) are **equivalent results** when the stamp holds; the verify step compares as functions on the ROC, not as text.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Memoized transform DAG**: results are cached by hash-cons id of `(signal, variable, convention, roc request, wish, tol)` in `LstMemoCache` (L0 per-lane / L1 shared sharded); a repeated sub-transform reached from two parents is planned once. One spectrum is shared by `L{f}`, `L{f'} = s F - f(0-)` and `L{t f} = -F'` requests on the same `f`; one pole analysis is shared by the stability verdict, the final-value guard and the inversion of the same `G(s)`.
- **Inversion node / weight cache** keyed by `(method, parameter, digits_work)`: Stehfest weights `V_k` (exact `Fraction`s), Talbot nodes and weights, Euler coefficients, GWR binomials; `F` sample sets reused across time points where the method allows (de Hoog, Dubner-Abate).
- **Hoisting** of loop-invariant requests (4.4); **batching** of loop-variant ones: one pole analysis, many `t`.
- **Exact-first**: a rational `F` is inverted exactly (PF + residues, `O(n**2)` coefficient work) and evaluated at all `t` in `O(n)` each; numeric inversion is used only when exact inversion is unavailable or more expensive.
- **Transfer-function chains**: `tf` series / parallel / feedback networks are reduced to **one** rational function and **one** cancellation before any inversion; `ifft`-like round-trip elimination is the analogue: `ilaplace(laplace(f))` with matching sidedness is `f H` (kept only if the ROC claim matches).
- **Dead transform elimination**: a result unused, or whose ROC proves emptiness, is removed.

## 9.2 Cost model and method dispatch

The planner estimates, per rung, `cost(r) = c_match(r) + P_pass(r) * (cost of the rest) + c_verify(r)`; the order of 7.1 is the default because `c_match` grows along it. Dispatch decisions that matter:

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| exact table hit, any wish | `Table` | `O(1)`, stamped `Tabulated` |
| symbolic or `Both` wish | full ladder | closed form + ROC required |
| rational `F` (or rational with delay) | `PartialFractions` + residues, exact | `O(n**2)`, `ExactRing`; numeric only for `n > exact_n_max` (default 64) |
| `Numeric` wish, closed form available and cheap | evaluate the closed form | `O(1)` per `t`, exact |
| `Numeric`, one time point, real-evaluable smooth `F` | Stehfest with derived `N` and precision | `N` real evaluations (cheapest: 16 versus 24 complex) |
| `Numeric`, one time point, branch cut / poles on the negative axis, continuation certified | fixed Talbot | `M ~ 16-24` complex evaluations, `~ 0.6 M` digits |
| `Numeric`, oscillatory `f`, unknown continuation, or discontinuous `f` | Euler (27 complex) | no continuation needed; midpoint at jumps |
| `Numeric`, **`K` time points in one window** | de Hoog (`2 M + 1` shared) when `K >= 2` | *computed*: with `M = 20` de Hoog costs `41` evaluations in total; Talbot (`M = 24`) costs `24 K`: `48` at `K = 2`, `72` at `K = 3`; Euler `54`, `81`; Stehfest (`N = 16`) `32` real at `K = 2` but only for smooth monotone `f` |
| target above double precision (`> 12` digits) | GWR (real-axis, extended precision) or extended-precision Talbot | digits derived in 7.14; **`E16077` if above `inv_digits_max`** |
| `F` completely monotone (recognised) | Stehfest / GWR with positivity | non-negative result, exact `V_k` in rationals |
| noisy / measured `F` | regularised inversion (7.12 rung 9) | never a closed form |
| `E16072` proved | no search of the proved-negative space | negative stamp |

**Default budgets** (*target*, not measurements): ladder budget 256 rung applications and 5 ms planning wall time per request on a worker lane; `peel_budget` 16; `n_points` 16; `tol_stamp` 1e-9; `duality_depth` unused (no duality rung); hand-off wait deadline 50 ms before the plan proceeds without that rung (`E16078` recorded only if the rung was mandatory); Laplace-specific: `inv_digits_max` 120, `stehfest_n_max` 40, `gwr_m_max` 40, `talbot_m_max` 64, `routh_exact_n_max` 64, `ode_order_max` 32, `c_margin` 1.0. Exceeding the *ladder or wall* budget raises `E16077` and leaves the numeric fallback available.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consed sub-signals are shared across requests. Before planning each signal the **simplifier** performs only transform-preserving rewrites: constant folding, `e**a e**b -> e**(a + b)`, power combination, cancellation of common factors in rational `F` (gcd), `delta(c t) -> delta(t)/abs(c)`, merging nested affine arguments into one scaled delay (7.3), `H(t - a) H(t - b) -> H(t - max(a, b))`. Expansion (`sin -> exponentials`, product of sums) only when it creates a table hit. Every rewrite is **ROC-aware**: a cancellation that removes a pole (`(s - 1)/((s - 1)(s + 1))`) may **enlarge** the ROC and is recorded as such; a rewrite never turns an `F` with a proved ROC into one with an unproved ROC.

## 9.4 `[TEC]` Transform cost units and budgets shared with the sibling engines

Cost units are those of FST 9.4: one **table probe** = 1; one **rung application** = 8; one **real flop** of a numeric plan = `1/64`. A complex evaluation of an `F` program of `m` nodes counts `4 m` real flops; extended-precision arithmetic multiplies by `(digits_work/16)**1.6` (planning heuristic). The `TecConfig` fields (`ladder_budget`, `peel_budget`, `n_points`, `tol_stamp`, `handoff_deadline_us`, `strict`, `convention_policy`, `allow_unverified`) are reused unchanged; this engine adds only its own method budgets (above).

---

# 10. CROSS-ENGINE HAND-OFFS

## 10.0 `[TEC]` The hand-off protocol — Laplace instantiation

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. The protocol, the `TecHandoff` struct (`request_id` = content hash of the typed payload, `deadline_tc`, `peer_tree_sha_lo`, `mandatory`) and the stale-reply rule are those of FST 10.0, used unchanged. `TecHandoff.engine` takes the `TecPeer` values of FST 10.0 (0 Deriv, 1 PartialFractions, 2 Limits, 3 Series, 4 Integral, 5 Residue, 6 FuncApprox, 7 Solve, 8 FactorExpand, 9 Matrix, 10 Laplace, 11 Z, 12 Mellin, 13 Hankel, 14 Sequences); **the Fourier engine, a peer of this engine, has no `TecPeer` value there** (the FST is the TEC owner): this engine uses `15 = Fourier` (**PENDING CONVENTION**, listed in 18.6). Peer file names follow the `<catalog>-shadow-tree-engine.md` convention.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) |
| 3 | Series engine | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) |
| 4 | Integral engine | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) |
| 5 | Residue engine | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../../math/functional-approx/functional-approx.md) |
| 11-13, 15 | Sibling transforms | [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md), [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) |
| 14 | Sequences engine | [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), catalog [`sequences.md`](../../math/sequences/sequences.md) |

## 10.1 Derivative GST: property proofs, parameter derivatives, and the exact adjoint rules

**Direction 1 (LST asks).** (a) `f'` and `f^(n)` for checking the derivative theorem on a concrete signal and for the **residual check** of an ODE solution (7.9, 8.4); (b) `F^(n)(s)` of a *result expression* for the weight rule `L{t**n f} = (-1)**n F^(n)` (differentiation in `s` of the closed form); (c) **parameter derivatives** of a closed-form transform or solution. The wire types are the IST's `DerivRequest`/`DerivReply`.

**Parameter derivatives and the Leibniz certificate** (ordinal 799). `d/dp L{f(t; p)}(s) = L{d f/dp}(s)` holds when `d f/dp` has an integrable majorant `M e**(-(sigma - sigma_0) t)` uniformly in a neighbourhood of `p`, i.e. for `Re s` **strictly inside** the ROC. The LST reports the certificate to the GST:

```vetra
$struct: LstLeibnizPlan {
    u32 inner_request;          # request for L{d f/dp}, planned like any request (or the closed form differentiated directly)
    u8  conditions_ok;          # 1: certificate below holds
    u8  certificate;            # 0 closed form differentiated directly, 1 dominated convergence (majorant with sigma > sigma_0 found), 2 distributional (always valid for causal distributions of exponential type), 3 none
}
```

*Checked* (Example A): the step transform `Y(s; zeta) = w_n**2/(s (s**2 + 2 zeta w_n s + w_n**2))`, `zeta = 0.5`, `w_n = 2`, `s = 1.5`: `dY/dzeta = -2 w_n**3/((s**2 + 2 zeta w_n s + w_n**2)**2) = -0.186998`, central difference of `Y` `-0.186998`, and the transform of the **time-domain** parameter derivative `d y/d zeta` (central difference in `zeta` of the closed-form step response, integrated against `e**(-1.5 t)`) gives `-0.186998` (difference `4e-12`); the sensitivity at `t = 1` is `d y/d zeta = -0.716547`.

**Direction 2 (the GST asks): the exact adjoint rules.** A transform is **linear**, so the gradient of a transform output is a transform of the cotangent. Cotangent and inner-product conventions are **those of FST 10.1** (stated once there): `X_bar = dL/dRe X + i dL/dIm X`, `x_bar = A^H X_bar` for complex input, `Re(A^H X_bar)` for real input; continuous measures `dt`, `dw`, with real test functions for the bilinear continuous pairing.

| # | Operator | Adjoint (exact) | Verified |
| :-: | :--- | :--- | :--- |
| 1 | unilateral `L` sampled at `s_k` (`F_k = integral f e**(-s_k t) dt`) | `f_bar(t) = Re sum_k y_k e**(-conj(s_k) t)` for real `f` (complex `f`: without `Re`) | `f = e**(-t)`, `s = (0.5 + i, 2 - 0.5 i)`, `y = (0.3 - 0.7 i, -1.1 + 0.2 i)`: `<L f, y> = Re sum conj(F_k) y_k = 0.007900208`, `<f, L^H y> = 0.007900208` (difference `5e-16`) |
| 2 | Bromwich-line operator `L_c f = F_A{f e**(-c t)}` on `s = c + i w` | `L_c^* g(t) = e**(-c t) integral g(w) e**(i w t) dw = 2 pi e**(-c t) F_A^(-1){g}` (FST 10.1 rule 1 with `ca = 1`: the factor `1/(2 pi i)` of the Bromwich formula is absorbed by `ds = i dw`) | `f = e**(-t) H`, `c = 0.5`, `g = e**(-w**2)`: `<L_c f, g> = integral g/(1 + c + i w) dw = 1.0102904`, `<f, L_c^* g> = 1.0102904` (difference `1.1e-10`, quadrature) |
| 3 | Bromwich inverse `L_c^(-1) F = e**(c t) (1/(2 pi)) integral F(c + i w) e**(i w t) dw` | `(L_c^(-1))^* h(w) = (1/(2 pi)) integral h(t) e**(c t) e**(i w t) dt` (**domain**: `h` must decay faster than `e**(-c t)`; otherwise the adjoint is formal and flagged `Formal`) | follows from 2 (`(L_c^(-1))^* = (L_c^*)^(-1)`) |
| 4 | numerical inversion as a **weighted sum of samples** `f_hat(t) = sum_k a_k(t) F(s_k(t))` (Stehfest: real `a_k = (ln 2/t) V_k`; Talbot / Euler: complex `a_k`) | `F_bar_k = f_bar * conj(a_k)`; for real `F` samples `F_bar_k = f_bar * a_k` | random complex weights, central differences of `Re sum a_k F_k` against `conj(a_k)`: maximum defect `5.2e-11` (`M = 6`). **Conditioning**: the adjoint inherits the magnitude of the weights (`10**(0.6 N)` for Stehfest), so a gradient through an inversion needs the **same `digits_work`**; the planner prefers the analytic derivative of the closed form (certificate 0) over differentiating through the algorithm |
| 5 | causal convolution / LTI system `y = h * u` (`G(s) = L{h}`) | `u_bar(t) = integral(t..inf) h(tau - t) y_bar(tau) d tau` (an **anticausal** correlation); in `s`: the adjoint system `G(-s)^T` (poles reflected, so the adjoint of a causal stable system is anticausal and stable in reversed time) | follows from 1 and the convolution theorem |
| 6 | delay `S_a g = g(t - a) H(t - a)` | advance restricted to `t >= 0`: `S_a^* g(t) = g(t + a)`, `e**(-a s) -> e**(+a s)` on the adjoint side | by definition |
| 7 | state-space system `(A, B, C, D)` | adjoint system `(A^T, C^T, B^T, D^T)` run backward in time (transposed transfer matrix `B^T (s I - A^T)^(-1) C^T + D^T`) | follows from 5 |
| 8 | ODE solution map `(ic, g) -> y` | linear in `ic` and `g`; the Jacobian in the forcing is the system of rule 5; parameter gradients by the Leibniz certificate (above) | Example A |
| 9 | differentiation `s F - f(0-)`, `integral`, `F/s` | `d/dt` is adjoint to `-d/dt` plus the boundary term `f_bar(0)`; `integral(0..t)` is adjoint to `integral(t..inf)` | by integration by parts |

*Checked in pure Python* for rows 1, 2 and 4 (numbers above). The adjoint plan is emitted as an `LT_ADJOINT` op (12.5) pointing at the **same inversion nodes with the conjugated weights** and the scalings above, so an `ilaplace(G * laplace(u))` layer costs a forward and a backward pass with no extra kernel code.

## 10.2 Integral engine: defining integrals, partial integrals, branch-cut contours

The IST ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) hands integrals of Laplace-kernel shape to the LST as `TransformRequest{kind = 0 (Laplace) or 3 (InvLaplace)}`; the LST answers with `TransformReply{expr, strip_of_convergence}` where the strip is the **ROC** of 7.7 (a half-plane or strip in `Re s`; the whole plane when `Entire`). In the other direction the LST calls the IST for: (a) the **defining integral** on a table miss (rung 19; the request is `integral(0-..inf) f(t) e**(-s*t) dt` with `s` a parameter, wish `Both`, **asking for the convergence region**, which becomes the ROC); (b) the **partial integral** `integral(0..a) f(t) e**(-s*t) dt` of the non-causal shift rule (ordinal 788); (c) the **branch-cut line integral** `(1/pi) integral e**(-r t) Im F(r e**(-i*pi)) dr` of 7.15; (d) the integrals of the Plancherel stamp (8.4). **Cycle guard**: the LST never calls the IST for an integral that the IST produced from the LST in the same plan (the `request_id` chain has depth 2).

## 10.3 Residue engine (Bromwich closing contour)

The LST **owns the contour decision and the arc-vanishing proof** (7.13: Jordan conditions, delay windows) and asks the residue engine only for poles and residues, using the IST's wire types:

```vetra
$struct: ResidueRequest { u32 f; u32 var; u8 contour; u32 param; u8 want; u64 tc; }   # f = F(s) * e**(s*t), s the variable, t a symbolic parameter
# contour (IST codes 0 upper semicircle, 1 lower semicircle, 5 indented): this engine adds 6 = Bromwich vertical line with LEFT arc (PENDING CONVENTION)
# want = 1: individual (location, order, residue_expr) so that the t-dependence stays symbolic; one call serves every t > 0 regime
```

The poles of `F(s) e**(s*t)` do not depend on `t`, so **one request** yields `residue_expr` containing `e**(s_k*t)`; the LST assembles `f(t)` per regime (delay windows: `t < a` and `t > a`). For **infinitely many poles** the reply is a *parametrised family* `s_k` with residue formula (the `Series` result of 7.13), not a list. Reply failures (`status != 0`: essential singularity on the contour, non-isolated singularity, branch cut) fall to 7.15 / numerics.

## 10.4 Partial-fractions engine (rational transforms and transfer functions)

Rational `F(s)` and rational transfer functions go to the partial-fractions engine through the IST's `PfRequest` (`field = 1` complex linear factors over the splitting field, `hermite_first = 0`, `want` = decomposition, **plus exact gcd cancellation** used by the value-theorem and stability guards); the LST maps each returned term to a catalog row (`A/(s - r) -> A e**(r t) H(t)`, `A/(s - r)**m`, conjugate pairs `(B s + C)/((s + a)**2 + w**2)`) and sums by linearity; the real parts of the poles fix the **ROC** (`Re s > max Re r`) and the causality of the result (7.12). The *improper* part is split first (polynomial division, impulsive terms). A rational `F` with a pole **on the imaginary axis** keeps `c > 0` for the Bromwich line; poles of high multiplicity use the Heaviside repeated-pole formulas (`I508`).

## 10.5 Limits engine (order, regularity, endpoint values, asymptotics)

The LST uses the limits engine ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md); wire types `LimitRequest`/`LimitReply`) for: (a) the **exponential-order test** (`leading_exp` of `abs(f)`, `limsup ln abs(f)/t = sigma_0`, ordinal 733), which gives the ROC abscissa and proves non-existence; (b) `lim_(t->0+) f(t)/t` (the division rule, 798), `f(0+)`, `f(0-)` for the derivative rule, `lim (f(t) - f(t0))`-type jump sizes; (c) `lim_(s->inf) s F(s)` and `lim_(s->0) s F(s)` **after** the guard of 7.8; (d) the behaviour of `F` as `s -> +inf` (Watson, 746, 1002) and of `s F` near `s = 0` (Tauberian conditions, 993-995); (e) removable singularities of `F` and of `f` (`sin(t)/t` at `0`); (f) moments `(-1)**n F^(n)(0)` (753) when `F` is regular at `0`.

## 10.6 Series and sequences engines

([`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md)) Uses: (a) the **Watson-lemma** expansions `F(s) ~ sum a_n Gamma(lambda_n + 1)/s**(lambda_n + 1)` from the small-`t` series of `f` (1002-1004) and the large-`t` / small-`s` correspondences; (b) **series inversion** `F = sum a_n/s**(n+1) -> sum a_n t**n/n!` (`I516`) with convergence radius `R`; (c) the sums behind periodic and comb transforms (`sum e**(-n*s*T)`, geometric and polynomial-geometric); (d) **Tauberian conditions on sequences** (996-1001: `n a_n -> 0`, `n a_n >= -K`, `a_n = O(1/n)`) delegated for the series-side facts; (e) **sampled transforms** `sum x[n] e**(-n s T)` (769) whose closed forms and region come from the sequences engine. Wire type: the IST's `SeriesRequest`/`SeriesReply`.

## 10.7 Functional-approximation tree (numerical inversion rules, regularisation)

The numeric rules of 7.14 and 7.17 are owned by the functional-approximation tree ([`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)): nodes, weights, extrapolation, orthogonal-polynomial expansions (Laguerre, Chebyshev), Pade and rational fits, quadrature. The LST uses the IST's `QuadRequest`/`QuadReply` for N1-N3 and three LST-specific requests (**PENDING CONVENTION** names):

```vetra
$struct: LstInvRequest {        # numerical inversion: the LST owns the TARGET, the class of F, the continuation certificate and the precision budget
    u32 f_program; u32 singular_set;     # evaluable F and its sorted singular set (poles, cuts)
    f64 t_lo; f64 t_hi; u32 n_t;         # time window and number of points
    f64 tol_abs; f64 tol_rel; u16 digits_target;
    u8  f_class;                         # 0 smooth monotone real-evaluable, 1 completely monotone, 2 cut / poles on the negative axis, 3 oscillatory, 4 discontinuous, 5 unknown
    u8  continuation_ok;                 # 1: analytic continuation of F to Re s < 0 certified along contours (branch discipline, 7.14)
    u8  complex_eval;                    # 1: F can be evaluated at complex s
    f64 sigma_a;                         # abscissa of absolute convergence: every Bromwich abscissa c must exceed it
    u16 max_digits;                      # arithmetic available (LstConfig.inv_digits_max)
    u8  method_hint;                     # LstInvMethod or 0
    u64 seed;
}
$struct: LstInvReply {          # the peer chooses within the allowed families and returns the full program description
    u8 method; u16 n_param; f64 c; u16 digits_work; u32 n_eval;
    $arr[f64] t; $arr[f64] f_est; $arr[f64] err_est;
    u8 rigorous; u8 status;              # status 0 ok, 1 precision unattainable, 2 method not applicable (guard failed), 3 budget
}
$struct: LstRegularRequest {    # ill-posed inversion (ILL): Tikhonov / truncated SVD / discrepancy / maximum entropy
    u32 forward_op; u32 data; f64 lambda;      # lambda = 0: the peer selects it (L-curve / discrepancy), deterministic seed
    u8 rule;                                   # 0 Tikhonov, 1 Tikhonov with smoothness, 2 truncated SVD, 3 maximum entropy
    u64 seed;
}
```

Replies carry the estimate, the error estimate, the evaluations used and `rigorous` (only for proved bounds). The LST **verifies the reply independently** (the second-family agreement of 7.14, the continuity / conjugate-symmetry test along the contour) and **rejects** a reply whose `digits_work` exceeds `max_digits` or whose method guard fails (`status 2`).

## 10.8 Sibling transform engines (Fourier, Z, Mellin, Hankel)

All four share the TEC (3.2). Wire types are the IST's `TransformRequest`/`TransformReply` (kinds 0 Laplace, 1 Fourier, 2 InvFourier, 3 InvLaplace, 4 Mellin, 5 Hankel, 6 Z, 7 InvZ). The LST **answers kinds 0 and 3**; for kinds 1, 2 and 4-7 it is the caller. Cycle guard: `request_id` chains of depth 2; the `Sibling` rung has `sibling_hops_left = 1` (7.1).

| Sibling | Relation | Direction |
| :--- | :--- | :--- |
| **Fourier** ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md)) | `F{f}(w) = B{f}(i w)` iff `sigma_lo < 0 < sigma_hi` (761, 7.7); with the imaginary axis **on the ROC boundary** the transform is a boundary-value distribution (Sokhotski-Plemelj) computed by the FST; with the axis **outside** the ROC (poles in the right half-plane, `sigma_0 >= 0`) the signal is not Fourier-transformable and the FST's growing-signal answer (`E16062` with a Laplace hand-off, FST 10.8) is matched by this engine's answer: the ROC and `L{f e**(-c t)}` on the Bromwich line `Re s = c` | both ways: the FST asks for causal rows and for `L(i w)` on the axis; the LST asks the FST for the boundary-value distribution and for `F{f e**(-c t)}` (the Bromwich integral is a Fourier inversion, `L_c = F_A M_(e**(-c t))`, 10.1 rule 2) |
| **Z / inverse Z** ([`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md)) | sampled signal `sum x[n] delta(t - n T)` has `L = X(z)` at `z = e**(s T)` (769): the transform is **`2 pi i/T`-periodic in `s`**, the ROC `Re s > sigma` maps to the exterior of `abs(z) = e**(sigma T)`; pole map `z = e**(p T)` (770); ZOH, Tustin, impulse invariance, matched Z (1015-1019, 7.10) | the LST asks the Z engine for the sequence-side closed form and region; the Z engine asks the LST for the continuous-time pole / ROC facts |
| **Mellin** ([`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md)) | `M{f}(z) = B{f(e**(-x))}(z)` (762), `L{f(e**(-t))}(s) = integral(0..1) u**(s-1) f(u) du` (763), `integral s**(z-1) F(s) ds = Gamma(z) integral t**(-z) f(t) dt` (764); the ROC translates to the fundamental strip | both ways |
| **Hankel** ([`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md)) | `integral(0..inf) e**(-s r) J_0(k r) dr = 1/sqrt(s**2 + k**2)` (767); `J_n`, `I_n` rows | the LST asks Hankel for radial transforms of the space variable of a PDE (7.9); Hankel asks the LST for the exponential-kernel rows |

## 10.9 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of a polynomial / of a characteristic quasi-polynomial, **inequality sets** for parametric Routh-Hurwitz, breakpoints of piecewise signals, margin equations on `s = i w` | stability regions in the parameters (7.10), switching times, delay-equation roots (Lambert W) |
| Factor/expand engine | exact gcd, factorisation over `Q(params)`, completing the square, expansions that create table hits | pole-zero cancellation (7.8-7.10), denominators `(s + a)**2 + w**2`, product-to-sum |
| Matrix engine | resolvent / Faddeev-LeVerrier, controllability and observability ranks, Riccati / Lyapunov, matrix exponential | state-space transfer matrices, `e**(t A)` (7.9-7.10) |
| ODE / PDE catalogs ([`ode.md`](../../calculus/differential-equations/ode/ode.md), [`pde.md`](../../calculus/differential-equations/pde/pde.md)) | classification of the equation (constant coefficients, polynomial coefficients, linear / nonlinear) | the LST accepts only the Laplace-solvable classes (7.9); these catalogs have **no shadow-tree engine** in the current allocation, so the LST reads their classification rules through the container API only |

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `lst_summary(def_id, typed_ast_hash, fwd_tree_sha, inv_tree_sha)`. A callee used as a signal or as a system is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; recursion iterates `depends_on_param` to a fixed point (monotone, finite lattice).
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's LST, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; a **forward or inverse tree epoch/SHA change** (new or patched rule) invalidates exactly the LSTs that used a changed leaf (the LST records `rule` ordinals; the patch lists retired ordinals); a **peer SHA change** invalidates the plans that used that peer's rules; a change of the **default convention** (sidedness!) or of the **inversion cost table / `inv_digits_max`** invalidates all plans keyed with the old value.
- **Cache keys** include both tree SHA-256 values and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one LST per instantiation; rule programs are shared through the trees' hash-consing; inversion nodes and weights are shared per `(method, parameter, digits_work)`.
- **Stale numeric results**: a plan that fell to a numerical-inversion realisation records its method, parameters, `c`, `digits_work`, tolerance and seed; changing any of them invalidates only that plan.

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, depends_on_param, plan handles, lti flag
    ClassLstSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params,
                           lti: { transfer function, poles, zeros, relative degree, stability class, delay, dc gain } }
for each $ppl P:
    stages = P.stage_list
    for each maximal stage run  [laplace | tf-multiply | ilaplace]*:
        build one LtiOperator { transfer function, delay, initial-state map, sidedness, ROC }      # cancels transforms, multiplies and re-cancels transfer functions, hoists the pole analysis
```

- **LTI classes** (impulse response `h(t; params)` or `G(s; params)`): the class summary records the closed-form transfer function, its pole set, relative degree, **stability class** (exact Routh-Hurwitz in the parameters where the solve peer returns an inequality set) and causality; `d G/d param` is available analytically through the Leibniz plan (10.1) rather than by differentiating a numerical inversion; the **adjoint** of the system method is the transposed system of 10.1 rule 5 / 7.
- **Controller + plant + feedback** compositions are reduced to **one** rational function with one cancellation (the cancelled modes recorded as uncontrollable / unobservable); the closed-loop characteristic polynomial feeds the stability verdict.
- **Delay classes** record the delay and the Pade order requested; a delay system keeps `e**(-a*s)` exact.
- **Queue / renewal classes** export their LST (`phi(s)`) with its ROC and moments (7.16).
- **State-space sequence models** (F:P10.C02) export `(A, B, C)`, the kernel `K(t) = C e**(t A) B` and its discretisations (ZOH, bilinear) to the Z engine.
- **Round-trip elimination across calls**: `ilaplace(laplace(f))` split over several functions is cancelled when summaries show matching sidedness and ROC.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `lst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `lst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `lst_roc` | `(request_id)` | matched signal | no |
| `lst_rung[k]` | `(request_id, technique, attempt)` | ROC; sub-request results | no |
| `lst_convert` | `(leaf, from_conv, to_conv)` | matched leaf | no (pure, memoised) |
| `lst_plan_inv` | `(method, n_param, digits_work, tol)` | cost table | no (pure, cached: exact `Fraction` / extended-precision weights) |
| `lst_handoff[e]` | `TecHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `lst_verify` | `(result_id)` | result; opposite-direction plan; second-family inversion | no |
| `lst_summary` | `(def_id, tree_shas)` | callee summaries (`$handle`) | no |
| `lst_plan` | `(def_id, request, wish, tol, convention, O)` | verified results | no |
| `lst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `PartialFractions` and `Residue` on a rational `F`; `Talbot` and `Euler` as primary and verifier of one numerical inversion) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache. Independent **terms of a sum**, independent **time points** of one inversion and independent **equations of a system** are independent tasks.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per pair of tree SHAs |
| Inversion node / weight table publish | 1 atomic release store | once per `(method, parameter, digits_work)` |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15 % for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16077` with `queue_full` detail). Hand-off tasks use their own bounded ring per peer. The preparation of one inversion table is a single-flight task: concurrent requests for the same `(method, parameter, digits_work)` wait on one `$handle` (extended-precision weights are expensive to build).

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains; inversion tables follow the same rule.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic path** (Euler inversion for numerical requests, Gauss-Laguerre / quadrature for forward ones) while the optimised plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `LT_*` opcode group in the block **`0xF0..0xFF`** (**PENDING CONVENTION**: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`; allocation: GST `0x70..0x7F`, IST `0x80..0x8F`, limits `0x90..0x9F`, series `0xA0..0xAF`, residues `0xB0..0xBF`, partial fractions `0xC0..0xCF`, sequences `0xD0..0xDF`, Fourier `0xE0..0xEF`; this spec takes `0xF0..0xFF`; Z `0x0100..0x010F` (extended `u16` block), Mellin `0x0110..0x011F`, Hankel `0x0120..0x012F`, functional approximation `0x0130..0x013F`).

| Opcode | Name | Meaning |
| :-: | :--- | :--- |
| `0xF0` | `LT_EVAL_CLOSED` | evaluate a closed-form transform / solution program at `s` (or `t`) |
| `0xF1` | `LT_CONV` | convention remap (sidedness / label / sign, 7.2) applied to a program |
| `0xF2` | `LT_PROP` | property chain step (delay / s-shift / scale / derivative / convolution) |
| `0xF3` | `LT_ROC_GUARD` | guard on ROC membership (`Re s` in the claimed interval; pole exclusion; inversion window `t >= t0`) |
| `0xF4` | `LT_DIST` | distribution result: impulsive part + `pair(e**(-s t))` entry |
| `0xF5` | `LT_VALUE_THM` | guarded initial / final value (pole-location certificate checked at plan time, guard flag at run time) |
| `0xF6` | `LT_TF_EVAL` | rational transfer-function evaluation (Horner, delay factor), pole / zero tables |
| `0xF7` | `LT_PF_INV` | partial-fraction / residue inverse evaluation (sum of `A t**k e**(p t)` terms, impulsive part) |
| `0xF8` | `LT_BROMWICH_QUAD` | Bromwich / Hankel contour quadrature (deformed contours, branch-cut line integrals) |
| `0xF9` | `LT_NODES_REAL` | real-axis node-weight inversion (Stehfest, Gaver, Post-Widder extrapolation) |
| `0xFA` | `LT_NODES_COMPLEX` | complex node-weight inversion (fixed Talbot, Zakian) |
| `0xFB` | `LT_FSERIES` | Fourier-series inversion (Dubner-Abate, Euler, de Hoog, Weeks coefficient pass) |
| `0xFC` | `LT_GWR_HP` | Gaver-Wynn-rho in extended precision (digit count from the plan) |
| `0xFD` | `LT_ODE_SOLVE` | algebraic solve in `s` (`Y = (G + I)/P`) then dispatch to `0xF7` / `0xF6` |
| `0xFE` | `LT_ADJOINT` | adjoint plan entry (10.1) |
| `0xFF` | `LT_STAMP` | round-trip / Plancherel / pairing / two-method check (debug and strict builds) |

- **Tier-2**: stencils for `LT_TF_EVAL` Horner chains, `LT_NODES_REAL` / `LT_NODES_COMPLEX` weighted sums (copy-and-patch with node tables patched in), `LT_PF_INV` term sums.
- **Tier-3**: closed forms enter the sea-of-nodes graph (vectorization across time points, LICM of pole analysis, strength reduction of `e**(p t)` recurrences `e**(p (t + h)) = e**(p t) e**(p h)`); inversion weighted sums are vectorized across `t`; LTI operators are fused (11.1).
- **Deopt**: a guard on ROC membership (`LT_ROC_GUARD`) that fails (a runtime `s` outside the ROC, `t < t0`, a final-value query whose guard flag is cleared by a changed parameter) raises `$deopt` to Tier-1, which evaluates the regular part / the safe plan; the plan is re-specialized in the background.

## 12.6 Determinism

LST node numbering is the AST id; region dense indices are assigned in post-order; sets are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `LstTechnique` value among *verified* results, then smallest expression node count, then hash-cons id), never by completion order; spot-check points (`s_j`, time points), test functions and regularisation seeds come from a **deterministic PRNG seeded by (node id, plan hash)**. **Inversion tables are bit-reproducible**: parameters and precision are derived from the target only (7.14), weights (`V_k`, binomials, Talbot nodes) are computed once in exact rational or extended-precision arithmetic and rounded, a fixed summation order is used inside each method, parallel splitting only along independent time points (never reordering a floating-point reduction), so results do not depend on lane count. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, INVERSION KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [s or t points]) -> value` (closed form evaluated, or inversion program) with its **convention label, ROC, causality and result type** and (for `Symbolic` wishes) the expression handle; `Distribution` results expose `pair(e**(-s t))` and the impulsive part instead of a pointwise value | ROC guard (`LT_ROC_GUARD`) and error `E16075` on violation |
| Derivative GST | `LstLeibnizPlan` and **adjoint plans** (10.1), summaries | `conditions_ok` certificate; exact scales of 10.1 |
| Weights Update & Backpropagation Engine ([`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)) | adjoint plans for LTI / state-space layers, learned-kernel transfer functions, parameter gradients of closed-form kernels | rules 1, 2, 4, 5, 7 of 10.1; precision caveat for differentiation through inversion |
| Symbolic algebra / simplifier | expression handle + convention + type + ROC + stamp | stamp is never upgraded |
| `$std::control`, `$std::signals`, `$std::advmath` solvers | transfer functions (poles, zeros, relative degree, stability class), inversion programs (`InvPlanInfo`), discretisation requests, ODE / PDE solutions | `err_bound`, `err_is_rigorous`, exactness class, `digits_work`, seed |
| Documentation / query tooling | the technique trail (`--emit=lt-trace`) | deterministic order |

## 13.2 VIR `lt.*` group (PENDING CONVENTION)

`lt.eval_closed`, `lt.conv`, `lt.prop`, `lt.roc_guard`, `lt.dist`, `lt.value_thm`, `lt.tf_eval`, `lt.pf_inv`, `lt.bromwich_quad`, `lt.nodes_real`, `lt.nodes_complex`, `lt.fseries`, `lt.gwr_hp`, `lt.ode_solve`, `lt.adjoint`, `lt.stamp`. These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*`, the IST's `integ.*` and the FST's `ft.*` groups; they map one-to-one onto the opcodes of 12.5.

---

# 14. PUBLIC API (`$std::tree::laplace::shadow`)

```vetra
at $env:$path::$default <- "std.tree.laplace" get { "LaplaceTree", "LaplaceTreeBuilder", "LaplaceEmitter", "LaplaceEpochGuard",
                                                    "InvLaplaceTree", "InvLaplaceEmitter", "TalbotBromwich", "InvLaplaceEpochGuard", "ExprDag" }

$struct: LstConfig {                        # TEC budgets and policies are the shared TecConfig of FST 14
    $field: TecConfig tec;
    $field: LapConvention convention;       # default A: unilateral 0-, e**(-s*t), s
    $field: u32 max_region_nodes;           # safety cap, default 4_194_304
    $field: u32 inline_budget;              # callee inline threshold (VIR cost units)
    $field: u8  allow_numeric_fallback;     # numerical inversion / quadrature when the symbolic ladder fails
    $field: u8  numeric_first;              # 1 = enable the numeric-first rules of 9.2
    $field: u8  native_ok;                  # 8.3 Native policy for numeric requests
    $field: u16 inv_digits_max;             # largest working precision in decimal digits (default 120)
    $field: u8  stehfest_n_max;             # default 40
    $field: u8  gwr_m_max;                  # default 40
    $field: u8  talbot_m_max;               # default 64
    $field: u8  routh_exact_n_max;          # largest polynomial degree for the exact Routh array (default 64)
    $field: u8  ode_order_max;              # default 32
    $field: f64 c_margin;                   # Bromwich abscissa margin above sigma_a (default 1.0)
    $field: u32 lanes_pow2;                 # 2^k matching lanes
    $field: u32 max_eval_text_bytes;        # $eval text cap
}

$cls: "LstRocAlgebra" {                     # 7.7: the region algebra
    $static $method: "standard"() -> LstRocAlgebra;
    $mtd:"intersect"($self_ref, &LapRoc a, &LapRoc b) -> LapRoc;                       # sum, convolution: sufficient region, tight = 0 unless proven
    $mtd:"shift"($self_ref, &LapRoc a, f64 re_a) -> LapRoc;                            # s-shift
    $mtd:"scale"($self_ref, &LapRoc a, f64 alpha) -> Result[LapRoc, LstError];         # alpha > 0 unilateral; alpha < 0 bilateral reflects
    $mtd:"minkowski"($self_ref, &LapRoc a, &LapRoc b) -> LapRoc;                       # product theorem
    $mtd:"from_poles"($self_ref, &LapRoc seed, u32 singular_set, u8 side) -> LapRoc;   # tight ROC of a meromorphic closed form
    $mtd:"fourier_ok"($self_ref, &LapRoc a) -> u8;                                     # 0 in ROC: 1 legal, 2 boundary (FST hand-off), 0 illegal
}

$cls: "LstConventionRegistry" {             # 7.2; extends TecConventionRegistry (FST 14) with sidedness
    $static $method: "standard"() -> LstConventionRegistry;
    $mtd:"convert"($self_ref, &LstResult r, &LapConvention to) -> Result[LstResult, LstError];       # E16074 on a missing rule
    $mtd:"impulsive_part"($self_ref, &LstResult r) -> u32;                             # handle of sum c_k delta^(k)(t) at the origin
    $mtd:"close_left"($self_ref, &LapConvention c, f64 t) -> bool;                     # contour direction (7.2)
}

$cls: "LstRuleAutomaton" {                  # compiled RegexSet of transitions
    $static $method: "compile"(&LaplaceTree fwd, &InvLaplaceTree inv, &RegexLimits limits) -> $handle[Result[$own LstRuleAutomaton, LstMatchError]];
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_shas"($self_ref) -> ($arr[u8], $arr[u8]);
}

$cls: "LaplaceShadowTree" {                 # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[LstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[LaplaceRuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"roc_of"($self_ref, u32 request_node) -> &LapRoc;
    $mtd:"summary"($self_ref) -> &FunctionLstSummary;
}

$cls: "LstBuilder" {
    $static $method: "new"(&LaplaceTree fwd, &InvLaplaceTree inv, &LstRuleAutomaton automaton, LstConfig cfg) -> LstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[LaplaceShadowTree, LstError]];          # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[LaplaceShadowTree, LstError]];                # regex lexer path
}

$cls: "LstInverter" {                       # 7.14: method choice, parameters, precision
    $static $method: "new"(LstConfig cfg) -> LstInverter;
    $mtd:"choose"($self_ref, &LstInvRequest req) -> InvPlanInfo;                       # cost model only; deterministic
    $mtd:"digits_needed"($self_ref, u8 method, u16 n_param, u16 digits_target) -> u16; # Stehfest: target + ceil(0.6 N); GWR: ceil(2.1 M) + 10
    $mtd:"branch_ok"($self_ref, u32 f_program, u32 singular_set, u16 m) -> bool;       # continuation / conjugate-symmetry test along the contour nodes
}

$cls: "LstControlAnalyzer" {                # 7.10
    $static $method: "new"(LstConfig cfg) -> LstControlAnalyzer;
    $mtd:"routh"($self_ref, &$arr[f64] coeffs) -> (u16 rhp_roots, u8 marginal, u8 exact);          # exact rational arithmetic when coefficients are rational
    $mtd:"stability"($self_ref, &LstResult g) -> u8;                                               # 0 unstable, 1 marginal, 2 BIBO stable (after cancellation)
    $mtd:"value_guard"($self_ref, &LstResult f) -> u8;                                             # bit0 initial, bit1 final value theorem valid (7.8)
}

$cls: "LstPlanner" {
    $static $method: "new"(&LaplaceTree fwd, &InvLaplaceTree inv, &LstPeers peers) -> LstPlanner;
    $async $mtd:"plan"($self_ref, &LaplaceShadowTree lst, u32 request_node, LstWish wish, f64 tol, u64 tc) -> $handle[Result[LstPlan, LstError]];   # stages D-E
}

$struct: LstPeers {                         # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle partial_fractions; $field: $handle limits; $field: $handle series; $field: $handle sequences;
    $field: $handle integral; $field: $handle residue; $field: $handle func_approx; $field: $handle solve; $field: $handle factor_expand; $field: $handle matrix;
    $field: $handle fourier; $field: $handle z; $field: $handle mellin; $field: $handle hankel;
}

$cls: "LstEmitter" {
    $static $method: "new"(&LaplaceEmitter fwd, &InvLaplaceEmitter inv, &TalbotBromwich bromwich) -> LstEmitter;
    $async $mtd:"emit_vir"($self_ref, &LstPlan plan, u64 tc) -> $handle[Result[$buf[u8], LstError]];                         # lt.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &LstPlan plan, u64 tc) -> $handle[Result[$buf[u8], LstError]];                    # Tier-1 LT_* ops (0xF0..0xFF)
    $async $mtd:"emit_inv_kernels"($self_ref, &LstPlan plan, u64 tc) -> $handle[Result[$arr[u32], LstError]];                # Tier-2/3 kernel ids
    $async $mtd:"emit_adjoint"($self_ref, &LstPlan plan, u64 tc) -> $handle[Result[LstPlan, LstError]];                      # adjoint plan of 10.1
}

$cls: "LstAsyncService" {                   # query-cached async front
    $static $method: "start"(&LaplaceTree fwd, &InvLaplaceTree inv, LstPeers peers, LstConfig cfg) -> LstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionLstSummary, LstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, LstWish wish, f64 tol, u64 tc) -> $handle[Result[LstPlan, LstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, LstWish wish, f64 tol, u64 tc) -> $handle[Result[LstPlan, LstError]];     # $eval path, canonical-hash cached
    $async $mtd:"transform"($self_ref, TransformRequest req, u64 tc) -> $handle[Result[TransformReply, LstError]];              # IST / Fourier-facing: kinds 0 and 3
    $async $mtd:"leibniz_plan"($self_ref, u32 request_node, u32 wrt, u64 tc) -> $handle[Result[LstLeibnizPlan, LstError]];       # called by the derivative GST
    $async $mtd:"adjoint_plan"($self_ref, u64 plan_hash, u8 mode, u64 tc) -> $handle[Result[LstPlan, LstError]];                 # called by the derivative GST
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                    # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> LstPlanGuard;                                                                        # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> LstStats;
}

$cls: "LstPlanGuard" {                      # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &LstPlan;
}

$struct: LstStats { u64 functions; u64 requests; u64 phf_hits; u64 rev_hits; u64 regex_candidates; u64 regex_verified; u64 conversions; u64 handoffs;
                    u64 handoff_timeouts; u64 closed_forms; u64 distributions; u64 inversions; u64 numeric_plans; u64 roc_empty; u64 stamp_failures; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `lst_request_lifecycle_fsm`

```vetra
$struct: $state_lst_unseen        { $id: 0; u64 def_id; }
$struct: $state_lst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_lst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_lst_roc           { $id: 3; u32 requests; u32 empty_regions; }
$struct: $state_lst_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_lst_converting    { $id: 5; u32 leaf; u8 from_label; u8 to_label; }
$struct: $state_lst_awaiting      { $id: 6; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_lst_inverting     { $id: 7; u8 method; u16 digits_work; u16 n_param; }
$struct: $state_lst_verifying     { $id: 8; u32 result_id; u8 stamp_kind; }
$struct: $state_lst_planned       { $id: 9; u32 n_results; u64 cost_estimate; }
$struct: $state_lst_emitted       { $id: 10; u64 plan_hash; }
$struct: $state_lst_stale         { $id: 11; u64 old_plan_hash; u32 pins; }
$struct: $state_lst_failed        { $id: 12; str error_code; u32 node; }

$stmac: ($name <- "lst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_lst_unseen;

    $transition: ($from <- &$state_lst_unseen,      $to <- &$state_lst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_lst_classifying; }
    $transition: ($from <- &$state_lst_classifying, $to <- &$state_lst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_lst_matching; }
    $transition: ($from <- &$state_lst_matching,    $to <- &$state_lst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_lst_matching; }
    $transition: ($from <- &$state_lst_matching,    $to <- &$state_lst_roc,         $guard <- (all_levels_matched == true))     { $current_state <- &$state_lst_roc; }
    $transition: ($from <- &$state_lst_roc,         $to <- &$state_lst_planning,    $guard <- (roc_done == true))               { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_roc,         $to <- &$state_lst_failed,      $guard <- (roc_proved_empty == true))       { $current_state <- &$state_lst_failed; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_converting,  $guard <- (convention_mismatch == true))    { $current_state <- &$state_lst_converting; }
    $transition: ($from <- &$state_lst_converting,  $to <- &$state_lst_planning,    $guard <- (conversion_done == true))        { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_lst_awaiting; }
    $transition: ($from <- &$state_lst_awaiting,    $to <- &$state_lst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_inverting,   $guard <- (numeric_inversion_selected == true)) { $current_state <- &$state_lst_inverting; }
    $transition: ($from <- &$state_lst_inverting,   $to <- &$state_lst_planning,    $guard <- (nodes_and_precision_ready == true))  { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_inverting,   $to <- &$state_lst_failed,      $guard <- (precision_unattainable == true))     { $current_state <- &$state_lst_failed; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_lst_verifying; }
    $transition: ($from <- &$state_lst_verifying,   $to <- &$state_lst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_lst_planning; }
    $transition: ($from <- &$state_lst_verifying,   $to <- &$state_lst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_lst_planned; }
    $transition: ($from <- &$state_lst_planning,    $to <- &$state_lst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_lst_failed; }
    $transition: ($from <- &$state_lst_planned,     $to <- &$state_lst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_lst_emitted; }
    $transition: ($from <- &$state_lst_emitted,     $to <- &$state_lst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_lst_stale; }
    $transition: ($from <- &$state_lst_stale,       $to <- &$state_lst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_lst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8165` `LaplaceRuleNotFound`, `E8166` `LaplaceROCViolation`, `E8170` `LaplaceNotExpOrder`, `E8172` `LaplaceCatalogCorruptError` ([`laplace-tree-container.md`](./laplace-tree-container.md) section 13) and `E8173` `InvLaplaceRuleNotFound`, `E8174` `InvLaplaceROCMissing`, `E8180` `InvLaplaceCatalogCorruptError` ([`inv-laplace-tree-container.md`](../inv-laplacian/inv-laplace-tree-container.md) section 13) are *tree-lookup* errors and are carried unchanged inside `LstError` details; regex `E9290..E9299` (carried inside `LstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails; the IST's `E16001..E16008`, the residue engine's `E16021..E16028`, the Fourier engine's `E16061..E16068` and the other peers' blocks when a peer reply fails. The LST's own errors use the assigned block **`E16071..E16078`**; `E16079..E16080` are **left unused** for later LST extensions (`E16081` and above belong to the Z engine).

> **PENDING CONVENTION**: `LstError` -> `E16071..E16078` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted. **Catalog note**: the forward container states its error band as `E8165..E8176`, which already contains the inverse container's `E8173` and `E8174`; the two bands overlap (18.6).

```vetra
@error_band("E16071..E16078")
$enum: LstError : u16 {
    LstNoMethod,            # E16071: ladder exhausted with no closed form and numeric fallback disabled; Opaque signal without @lt_rule; non-Laplace-solvable equation (non-polynomial coefficients); ILL request without a regulariser
    LstUndefined,           # E16072: transform / inverse does not exist (proved divergent order: e**(t**2), e**(e**t), 1/t; empty ROC of a two-sided sum; advance e**(a*s), a > 0, as inverse; F not tending to 0 without a delta part), a distributional operation is undefined (delta * delta, H * delta at one point), or a value theorem is applied against its guard (pole in the right half-plane / on the axis)
    LstVerifyFailed,        # E16073: every candidate result failed its stamp (round trip / Plancherel / pairing mismatch, two inversions disagree, a claimed ROC point fails the defining integral)
    LstConventionError,     # E16074: unknown or unlabelled convention, a conversion with no rule (impulse at the origin under 0+), conflicting sidedness operands, bilateral inverse request without a ROC
    LstDomainViolation,     # E16075: a Distribution evaluated at its impulse time, F evaluated at a pole or outside its ROC at run time, inversion at t < t0, a required ROC / order not established in strict mode, numerical-inversion precision unattainable in strict mode
    LstTextError,           # E16076: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    LstBudgetExceeded,      # E16077: ladder budget, wall-time budget, inversion digits > inv_digits_max, build-queue backpressure, region-size cap or ODE order cap exceeded
    LstHandoffFailed        # E16078: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: LstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; str roc_note; }      # rung = LstTechnique where the failure occurred (255 = n/a)
$struct: LstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| `laplace(exp(t**2), t, s)`, `laplace(1/t, t, s)` (divergence proved) | `E16072` (`ProvenNone`, container `E8170` in detail) |
| `bilaplace(exp(t)*H(t) + exp(-t)*H(-t), t, s)` (right-sided `Re s > 1` and left-sided `Re s < -1`: empty intersection) | `E16072` (empty ROC) |
| `ilaplace(exp(2*s), s, t)`, `ilaplace(sqrt(s), s, t)` (not a transform of a function) | `E16072` (`1, s` are returned as distributions when allowed) |
| `delta(t)*delta(t)`, `H(t)*delta(t)` | `E16072` (7.6) |
| final value of `1/(s*(s - 1))` or of `1/(s**2 + 1)` | `E16072` with the pole certificate (7.8) |
| round trip, Plancherel or pairing mismatch beyond `tol_stamp`; two numeric inversions disagree | `E16073`; candidate discarded, ladder continues first |
| `L_0+{...}` mixed with `L_0-{...}` operands and no conversion rule; bilateral inverse without ROC | `E16074` (`E8174` in detail) |
| evaluating `F(s)` at a pole or for `Re s <= sigma_a`; evaluating `delta(t - a)` pointwise; `ilaplace` queried at `t < t0` | `E16075` (regular part and singular set returned in the detail) |
| Stehfest requested at 30 digits with `inv_digits_max` = 20 | `E16077` (the planner first re-plans to a method with a smaller requirement, 7.14) |
| `$eval` text too long / un-lexable | `E16076` |
| 256 rung applications used without a verified result | `E16077` (numeric fallback still available) |
| mandatory residue / partial-fraction / functional-approximation call timed out | `E16078` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { LstDir, LstReqKind, LstNodeKind, LstMatchSource, LstTechnique, LstExact, LstWish, LstInvMethod, LstFlag, LstError,
               LapSided, LapLabel, LapVarKind, LapSpace, LapRocKind },
    $struct: { LstNodeHot, LstNodeCold, LapConvention, LapRoc, LstResult, LstStep, InvPlanInfo, LstPlan, FunctionLstSummary,
               LstConfig, LstStats, LstLeibnizPlan, LstInvRequest, LstInvReply, LstRegularRequest, LstErrorDetail, LstMatchError, LstPeers,
               $state_lst_unseen, $state_lst_classifying, $state_lst_matching, $state_lst_roc, $state_lst_planning, $state_lst_converting,
               $state_lst_awaiting, $state_lst_inverting, $state_lst_verifying, $state_lst_planned, $state_lst_emitted, $state_lst_stale, $state_lst_failed },
    $obj:    { LstRocAlgebra, LstConventionRegistry, LstRuleAutomaton, LaplaceShadowTree, LstBuilder, LstInverter, LstControlAnalyzer, LstPlanner,
               LstEmitter, LstAsyncService, LstPlanGuard },
    $stmac:  { lst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (Simpson with 1e5..4e5 panels over finite truncations, RK4 with 2e4..4e4 steps, exact `Fraction` Stehfest weights, 28..60-digit `Decimal` Gaver-Wynn-rho, fixed Talbot and Euler contours, Newton roots for the delay equation, Durand-Kerner roots, exponential series for `e**(t A)`); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — an LTI class with `$param` fields: transfer function, stability, step response and a parameter derivative

```vetra
$cls: "SecondOrder" {
    $field: $param[float64] zeta;                                                       # damping ratio, 0 < zeta < 1 assumed by the guard
    $field: $param[float64] wn;                                                         # natural frequency, wn > 0
    $mtd:"tf"($self_ref) -> Tf { $ret tf([self.wn**2], [1, 2*self.zeta*self.wn, self.wn**2]); }
    $mtd:"stable"($self_ref) -> bool { $ret stable(self.tf()); }
    $mtd:"step"($self_ref, f64 t) -> f64 { $ret ilaplace(self.wn**2/(s*(s**2 + 2*self.zeta*self.wn*s + self.wn**2)), s, t); }
    $mtd:"d_step"($self_ref, f64 t) -> f64 { $ret diff(self.step(t), self.zeta); }
}
```

| id | request / flat line | class | technique / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `tf`: `Transfer`, relative degree 2, DC gain 1; poles `-zeta wn +- i wn sqrt(1 - zeta**2)` | — | `Transfer` (rung 14); Routh quadratic: `a_1 = 2 zeta wn > 0`, `a_0 = wn**2 > 0` (ordinal 892) | `Structural` | `Symmetry` (conjugate poles) |
| 2 | `stable`: `Stability` | — | exact Routh under the guards `zeta > 0`, `wn > 0` (inequality set from the solve peer): stable, class `BIBO` | `Handoff` | `Tabulated` |
| 3 | `step`: inverse of `Rs` with a pole at `0` and a complex pair | `Rs` | `PartialFractions` (rung 15): `1/s - (s + 2 zeta wn)/((s + zeta wn)**2 + w_d**2)`, table row 13: `y = 1 - e**(-zeta wn t)(cos(w_d t) + (zeta/sqrt(1 - zeta**2)) sin(w_d t))` (ordinal 836) | `Handoff` | `RoundTrip` |
| 4 | `d_step`: parameter derivative | — | GST differentiates the closed form (certificate 0, 10.1) | `Handoff` | `Quadrature` |

For `zeta = 0.5`, `w_n = 2` (`w_d = 1.732051`): `step(1) =` **0.849426** (RK4 integration of `y'' + 2 zeta w_n y' + w_n**2 y = w_n**2`, 20000 steps: `0.849426`, difference `2e-15`); overshoot `e**(-pi zeta/sqrt(1 - zeta**2)) =` **0.163034**, peak time `pi/w_d =` **1.813799**, peak value `1.163034` (RK4 `1.163034`). ROC of the step transform `Y`: `Re s > 0` (pole at the origin, tight); `Y(1.5) = 4/(1.5 * 9.25) =` **0.288288**, defining integral **0.288288**. Parameter derivative: `dy/dzeta (t = 1) =` **-0.716547** (central difference of the closed form); the transform check of 10.1: `dY/dzeta (s = 1.5) =` **-0.186998** (finite difference `-0.186998`; transform of the time-domain derivative `-0.186998`). Convention `A`, type `Function`, space `ExpOrder`, exactness `Symbolic`, `value_guard = bit0 | bit1 | bit2` after the stability verdict (the step response has the final value `1`: `s Y(s) = G(s)`, poles of `G` in the open left half-plane). The guards `zeta > 0`, `wn > 0` become `LT_ROC_GUARD` / `LT_VALUE_THM` checks unless the `$param` range annotation proves them (strict mode would raise `E16075` at plan time otherwise).

## 17.2 Example B — composite recognition: a delayed, damped, sinusoidal pulse

`laplace(exp(-2*(t - 3))*sin(5*(t - 3))*H(t - 3), t, s)`.

| id | flat line | class | note |
| :-: | :--- | :--- | :--- |
| 1 | `sub/2 V C3` -> `Ld`; `call:H/1 Ld` -> `Hs` | `Hs` | step window delayed by `a = 3` |
| 2 | `mul/2 Cm2 Ld` -> `L`; `call:exp/1 L` -> `Ed` | `Ed` | damping rate `-2` in the delayed argument |
| 3 | `call:sin/1 mul(C5, Ld)` -> `T` | `T` | modulation frequency `w = 5` |
| 4 | `mul/2 Ed T` -> `Fdamp`; `mul/2 Fdamp Hs` -> `Fdelay` | `Fdelay` | **delay-window fusion**, verified: the same `Ld` (`a = 3`) in all three factors |

Trail: `[Table: pass (composite), Linearity: pass (one term), Delay: applied (rules 2 / 106), SShift: applied (rules 3 / 105), Table: hit sin(w*t), w = 5]`. Derivation: with `u = t - 3`, `L{e**(-2 u) sin(5 u) H(u)} = 5/((s + 2)**2 + 25)` (s-shift by `a = -2`, ROC `Re s > -2`), then the delay `e**(-3 s)`: `F(s) = e**(-3 s) * 5/((s + 2)**2 + 25)`, ROC **`Re s > -2`** (delay does not move it), tight (poles `-2 +- 5 i`). At `s = 1 + 2 i` the closed form is **`0.007667899 - 0.000748613 i`**, the defining integral by Simpson on `[3, 60]` gives `0.007667899 - 0.000748613 i` (agreement `6e-17`). Convention `A`, type `Function`, support `[3, inf)`, flag `Delayed`, `Causal`; stamp `Quadrature` (design: 16 sample points inside the ROC; the single complex point above was run) plus `Symmetry` (`F(conj s) = conj F(s)`, real signal). Two rule applications and one table probe replace a general-purpose integration.

## 17.3 Example C — equality marker, failing marker, value-theorem guard, and the `0-` / `0+` derivative

**Equality marker.** `laplace(sin(1.3*t)*sin(1.3*t), t, s)`: `call:sin/1 L` -> `T`, `mul/2 T =`; the pattern `^mul/2 T =$` (no back-reference) selects the squared-trig leaf `sin(w*t)**2 -> 2 w**2/(s (s**2 + 4 w**2))`; verify confirms hash-cons equality. At `s = 0.9`, `w = 1.3`: **0.496110**; defining integral (`[0, 80]`, 4e5 panels) `0.496110`. ROC `Re s > 0` (poles `0`, `+- 2 w i`).

**Failing marker.** `laplace(sin(t)*sin(2*t), t, s)` gives `mul/2 T T2`: the marker is **false** (`w = 1` versus `w = 2`), no squared leaf is a candidate, no key matches, and the ladder expands by product-to-sum **because the expansion creates table hits**: `sin(t) sin(2 t) = (cos(t) - cos(3 t))/2`, `L = (1/2)(s/(s**2 + 1) - s/(s**2 + 9))`; at `s = 0.9`: **0.202747** (quadrature `0.202747`).

**Value-theorem guard** (7.8). `F = (s + 2)/(s (s + 1)(s + 3))`: exact cancellation finds no common factor; `s F` is analytic on `Re s >= 0`; **final value `2/3`** (`0.666667`), `f(t) = 2/3 - e**(-t)/2 - e**(-3 t)/6` with `f(30) = 0.666667`; the initial-value query returns **`0`** (relative degree `r = 2`). The failing case `F = 1/(s (s - 1))`: `lim_(s->0) s F = -1` while `f(t) = e**(t) - 1` (`f(5) = 147.413`): the pole `s = 1` in the right half-plane forbids the theorem, `E16072` with the certificate; `F = 1/(s**2 + 1)` has `s F -> 0` yet `sin(t)` has no limit: `E16072` (poles on the imaginary axis).

**Sidedness.** `laplace(diff(exp(-t)*H(t), t), t, s)`: the distributional derivative is `delta(t) - e**(-t) H(t)`, `L_{0-} = s/(s + 1) = 1 - 1/(s + 1)` (`f(0-) = 0`); under the **classical** `0+` convention the derivative is `-e**(-t)` on `t > 0`, `L = s F - f(0+) = -1/(s + 1)`. At `s = 0.7`: **0.411765** and **-0.588235** (quadrature of `-e**(-t) e**(-0.7 t)`: `-0.588235`), differing by exactly `f(0+) - f(0-) = 1`. The result carries `Impulsive` (weight `1` at `0`) under `Uni0m`.

## 17.4 Example D — `$eval` text: forward, convention, inverse with ROC, bilateral

```vetra
$async $fn:"repl_laplace"(&LstAsyncService svc, u64 tc) -> Result[LstPlan, LstError] {
    $var: $handle[Result[LstPlan, LstError]] h <- svc.eval_plan("laplace(t**2*exp(-3*t), t, s)", LstWish::Both, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> ROC -> plan -> verify, cached by canonical token hash
}
```

Tokens: `laplace IDENT`, `( OP`, `t IDENT`, `** OP`, `2 NUMBER`, `* OP`, `exp IDENT`, `( OP`, `- OP`, `3 NUMBER`, `* OP`, `t IDENT`, `) OP`, ... The Pratt parser yields a `Unilateral` forward request on `mul(pow(t, 2), exp(neg(mul(3, t))))`; flat lines `pow/2 V C2` -> `Pn`, `mul/2 Cm3 V` -> `L`, `call:exp/1 L` -> `Ed`, `mul/2 Pn Ed` -> table row `t**n * e**(a*t) -> n!/(s - a)**(n+1)` with `n = 2`, `a = -3`: **`2/(s + 3)**3`**, ROC `Re s > -3` (tight), at `s = 1.5` **0.021948** (quadrature `0.021948`). Convention `A`; Laplace-Carson (`E`): `s * 2/(s + 3)**3`.

**Inverse, text `ilaplace((s + 1)/(s**2 + 2*s + 5), s, t)`.** The native inverse PHF has no key for the literal; the expression is `Rs`, proper; PF over the splitting field gives the conjugate pair at `-1 +- 2 i`; the **fusion** `(B s + C)/((s + a)**2 + w**2)` with `B = 1`, `C = 1`, `a = 1`, `w = 2` (row 13 / `I512`): `e**(-t)(B cos(w t) + ((C - a B)/w) sin(w t)) H(t) = e**(-t) cos(2 t) H(t)`; ROC (unilateral default) `Re s > -1`, recorded as a default in the trail; at `t = 1`: **-0.153092** (fixed Talbot, `M = 24`: `-0.153092`; difference `2.7e-14`). Stamp `RoundTrip` (forward of the result by the shift and cosine rows reproduces `(s + 1)/((s + 1)**2 + 4)`).

**Bilateral and the ROC.** `bilaplace(exp(-abs(t)), t, s)` hits the bilateral row `e**(-a|t|) -> 2 a/(a**2 - s**2)`, `-a < Re s < a` (`a = 1`): `2/(1 - s**2)`, strip `-1 < Re s < 1`; at `s = 0.3`: **2.197802** (quadrature `2.197802`). The inverse of `1/((s + 1)(s - 1))` **depends on the ROC**: `-1 < Re s < 1`: `-e**(-abs(t))/2` (at `s = 0.3`: `-1.098901`, quadrature `-1.098901`); `Re s > 1`: `sinh(t) H(t)` (at `s = 2`: `0.333333`, quadrature `0.333333`); `Re s < -1`: `-sinh(t) H(-t)` (at `s = -2`: `0.333333`). The same expression `1/(s + 1)` is `e**(-t) H(t)` for `Re s > -1` and `-e**(-t) H(-t)` for `Re s < -1` (at `s = -2` the left-sided integral is exactly `-1 = 1/(s + 1)`). A bilateral inverse request **without** a ROC is `E16074`.

## 17.5 Example E — numerical inversion: method choice, precision and branch discipline

`f(t) = e**(-t)` at `t = 1` (`exact = 0.36787944117144`) from the program `F(s) = 1/(s + 1)`, target tolerance as stated:

| Plan | Parameters | Working precision | Result and error |
| :--- | :--- | :--- | :--- |
| Stehfest, `N = 16` | 16 real evaluations; `max abs(V_k) = 3.6e9` | **double (16 digits)**: `digits_target + ceil(0.6 N) = 7 + 10 = 17` borderline | error `7.5e-8` (the best double-precision choice; `N = 20` gives `1.5e-5`, `N = 24` `2.3e-3`, `N = 32` `2.7e3`) |
| Stehfest, `N = 24` | 24 real evaluations; `max abs(V_k) = 7.9e14` | **60 digits** (derived: `target 11 + 15 = 26`, planned `>= 28`) | error `2.0e-12`; `N = 32` at 60 digits: `1.1e-16` |
| Gaver-Wynn-rho, `M = 13` | 26 real evaluations (`F(j ln 2/t)`, `j = 1..26`) | **37 digits** (`ceil(2.1 * 13) + 10 = 38`) | error `4.3e-15`; the same program in 16-digit arithmetic stalls at `6.2e-8` |
| Fixed Talbot, `M = 16` | 16 complex evaluations, `r = 2M/(5t)` | double | `sin t` at `t = 3`: `4.2e-12`; `e**(-t)` at `M = 24`: `1.4e-14`; `M = 48` degrades to `6.7e-10` (rounding): `M ~ 16..24` |
| Euler (A = 18.4, n = 15, m = 11) | 27 complex evaluations on `Re s = A/(2 t)` | double | `e**(-t)`: `3.4e-9`; `sin t` (`t = 3`): `3.5e-9` |

**Oscillatory `f`**: `sin t` at `t = 3` (`0.14112001`): Stehfest `N = 12` gives `0.032029` (catalog `0.0320`), GWR `M = 13` (60 digits) `0.1411228` (error `2.8e-6`), fixed Talbot `M = 24` `0.14112001` (error `3.0e-13`), Euler error `3.5e-9`: the planner picks a contour or Fourier-series method for oscillation (9.2).

**Branch discipline** (the guard of 7.14). `F = 1/sqrt(s**2 + 1)` (inverse `J_0(t)`; `J_0(5) = -0.1775967713`): fixed Talbot (`M = 32`) with the **principal-branch** program gives `-0.173607` (error **`4.0e-3`**: the cut `s**2 + 1 < 0` lies on the imaginary axis for `abs(Im s) > 1` and crosses the contour); the **segment-cut** program `1/(s sqrt(1 + 1/s**2))` (cut on `[-i, i]`, the branch continued from the right half-plane) gives error **`1.3e-11`**; Euler with the principal-branch program (no continuation needed) gives `-0.17759678` (error `5.2e-9`). The plan records `continuation_ok = 0` for the principal program (the `M` versus `M + 4` agreement test fails) and selects Euler, or Talbot with the segment-cut program once the analysis certifies the cut. **Cost for `K` time points**: with `M = 20`, de Hoog uses `41` evaluations in total; Talbot `M = 24`: `24 K` (`48` at `K = 2`).

## 17.6 Example F — inversion ladder: improper part, Bromwich residues, branch cut; ODE and PDE solutions

- **Residues / partial fractions.** `ilaplace(1/((s + 1)*(s + 3)), s, t)`: rational, proper, both poles in the open left half-plane; cover-up `A_1 = 1/(s + 3)|_(s = -1) = 1/2`, `A_2 = 1/(s + 1)|_(s = -3) = -1/2`; **Bromwich closing to the left** (`deg Q - deg P = 2 >= 1`, Jordan holds): `f(t) = (e**(-t) - e**(-3 t))/2 H(t)`; at `t = 1`: **0.159046** (the same value as the FST's rational example with `s = i w`: `L(i w)` is the spectrum when `0 in ROC`, here `ROC = Re s > -1`). Poles: one residue request, `t` symbolic.
- **Improper.** `s**2/(s + 2)`: division `s - 2 + 4/(s + 2)` -> `delta'(t) - 2 delta(t) + 4 e**(-2 t) H(t)`, type `Distribution`; at `s = 3` both `s**2/(s + a)` and the transform of the three terms equal **1.8**.
- **ODE.** `y'' + 9 y = cos(3 t)`, zero state: `Y = s/(s**2 + 9)**2` (double poles at `+- 3 i`: resonance), `y = t sin(3 t)/6`; at `t = 2`: **-0.093138** (RK4 `-0.093138`, Talbot `-0.093138`); ROC `Re s > 0`; the final-value guard fails (poles on the axis).
- **PDE.** `u_t = u_xx`, `x = 1`, `u(0, t) = 1`, `u(x, 0) = 0`: `U = e**(-x sqrt(s))/s`, `u = erfc(x/(2 sqrt(t)))`; at `t = 0.5`: **0.317311** (fixed Talbot `M = 32`: `0.317311`, difference `1.4e-13`; flux problem `U = e**(-x sqrt(s))/s**(3/2)`: `0.166631` both ways).
- **Branch cut.** `ilaplace(exp(-sqrt(s)), s, t)`: `Qs`; the cut integral `(1/pi) integral e**(-r t) sin(sqrt(r)) dr` and the closed form `e**(-1/(4 t))/(2 sqrt(pi) t**(3/2))`: at `t = 1` **0.2196956** (Simpson `0.2196956`, end-point error `5e-8`; Talbot `M = 32`: `0.21969564474`). `ilaplace(1/sqrt(s), s, t) = 1/sqrt(pi t)` (exact, `Gamma(1/2)/(pi sqrt(t))`).

## 17.7 Example G — ROC algebra, delay, periodic functions, delay-equation stability

- **Cancellation enlarges the ROC.** `f = e**(t) H(t)` (`Re s > 1`), `g = -e**(t) H(t) + e**(-t) H(t)`; the intersection is `Re s > 1` (`tight = 0`), the PF peer finds the total `1/(s + 1)` (cancelled pole at `1`): ROC **`Re s > -1`**, `tight = 1`.
- **Convolution intersects.** `e**(-t) H * e**(2 t) H` (`Re s > -1` and `Re s > 2`): `(e**(2 t) - e**(-t))/3`, `F = 1/((s + 1)(s - 2))`, ROC **`Re s > 2`**; at `s = 3`: `0.25` (quadrature `0.25`).
- **Scaling scales.** `e**(-3 t) H = f(3 t)` with `f = e**(-t) H` (`sigma_0 = -1`): ROC `Re s > a sigma_0 = -3`; `(1/a) F(s/a) = 1/(s + 3)`, at `s = 1` `0.25`.
- **Empty two-sided intersection.** `e**(t) H(t)` (`Re s > 1`) plus `e**(-t) H(-t)` (`Re s < -1`): `E16072`.
- **Delay and Pade.** `e**(-s T)` at `s T = 0.5`: `0.606531`; first-order Pade `0.600000` (error `6.5e-3`), second order `0.606557` (error `2.7e-5`). **Delay stability**: `y' = -b y(t - 1)`: rightmost root real part `-0.032784` (`b = 1.5`, stable), `-1e-16` at `b = pi/2` (`+- 1.570796 i`, boundary), `+0.013114` (`b = 1.6`, unstable): the rule `a b < pi/2`.
- **Periodic.** Square wave, period `2`, at `s = 1.3`: periodic formula, `tanh(s T/4)/s` and the delayed-step series all give **0.439746**; ROC `Re s > 0`, poles `s = i pi k` on the axis (final-value guard fails).
- **Tustin.** `s = -1 + 2 i`, `T = 0.5`: `abs(z) = 0.6695 < 1`.

## 17.8 Example H — adjoint rules, state space, and an M/M/1 transform

**Adjoint of the sampled Laplace operator and of the Bromwich-line operator.** Rule 1 of 10.1: `<L f, y> = <f, L^H y> =` **0.007900208** (`f = e**(-t)`, two complex sample points); rule 2: `<L_c f, g> = <f, L_c^* g> =` **1.0102904** (`c = 0.5`, `g = e**(-w**2)`, difference `1.1e-10`); rule 4: for a Talbot-type weighted sum with random complex weights, the adjoint `F_bar_k = f_bar conj(a_k)` matches central differences to `5.2e-11`.

**State space.** `A = [[0, 1], [-2, -3]]`, `B = (0, 1)^T`, `C = (1, 0)`: `(s I - A)^(-1)` by Faddeev-LeVerrier (exact), `G = 1/(s**2 + 3 s + 2) = 1/(s + 1) - 1/(s + 2)`, poles `-1, -2` (Hurwitz quadratic), impulse response `e**(-t) - e**(-2 t)`; at `t = 1`: **0.232544** (exponential series of `e**(t A)`, entry `(0, 1)`: `0.232544`). Controllability matrix `[B, A B] = [[0, 1], [1, -3]]` has rank 2: minimal.

**Queue.** M/M/1, `lambda = 1`, `mu = 2`: `W_q*(s) = (1 - rho)(s + mu)/(s + mu - lambda)`, `rho = 0.5`: biproper (its limit at `s -> inf` is the atom `1 - rho`): `0.5 + 0.5/(s + 1)`, i.e. a mass `0.5` at `0` plus density `0.5 e**(-t)`; `W_q*(0.8) = 0.777778` both ways; total mass `W_q*(0) = 1`.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16077` (region cap) |
| Stage B match | `O(region)` PHF probes (forward and reverse) + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16071`, `LstMatchError` |
| Stage C ROC | `O(region)` interval arithmetic + `O(s)` peer limit / pole queries | region arrays | per request | `E16072`, `E16075` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)`; property chain `O(wrapper depth)` | memo DAG | tasks per request, speculative races | `E16071`, `E16077`, `E16078` |
| Convention conversion | `O(result size)` symbolic substitution | none | memoised, pure | `E16074` |
| Exact Routh array | `O(n**2)` rational operations (`n <= routh_exact_n_max`) | `O(n**2)` | pure, cached | `E16077` |
| Partial fractions + residues (rational `F`, degree `n`) | `O(n**2)` coefficient work, `O(n)` per time point | `O(n)` | per request | `E16078` |
| Numerical inversion | per time point: Stehfest `N`, GWR `2 M`, Talbot `M`, Euler `27` evaluations of `F`; de Hoog `2 M + 1` shared over a window | `O(n_eval)` + weight table | independent time points parallel | `E16077` (digits), `E16075` (strict) |
| Stage E verify | `O(n_points)` peer evaluations, or one opposite-direction plan, or a second-family inversion | stamp record | per result | `E16073` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16076` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `laplace_transform` / `inverse_laplace_transform` | Mathematica `LaplaceTransform` / `InverseLaplaceTransform` | `mpmath.invertlaplace` | Control toolboxes | **Vetra LST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Region of convergence | returns an abscissa and conditions | conditions on request | n/a | n/a | **`LapRoc` with `tight` flag on every result; algebra of 7.7; empty ROC is an error** |
| Sidedness / initial values | unilateral | unilateral and bilateral variants | n/a | initial states | **registry `0-` / `0` / `0+` / bilateral with exact conversion (7.2, 7.6)** |
| Distributions at the origin | delta in some results | generalized functions | n/a | n/a | **impulsive part typed; legality table; pairing stamp** |
| Value theorems | none | none | n/a | applied by the user | **guards by pole location after exact cancellation (7.8)** |
| Stability | none | n/a | n/a | Routh / poles numerically | **exact Routh-Hurwitz, parametric inequality sets (7.10)** |
| Inverse | table / residues, limited | table + contour | numerical only | numerical / PF | **one ladder: table, property, division, PF, residues, branch cut, series, numerical, regularised (7.12)** |
| Numerical inversion | n/a | numerical on request | Talbot, Stehfest, de Hoog (user-chosen, user-set precision) | n/a | **method chosen from the class of `F`; parameters and working precision derived; branch-discipline guard; second-family verification (7.14)** |
| Equations (ODE / PDE / delay) | partial | `DSolve` with transforms | n/a | LTI only | **solved in `s` with ROC and stamps; PDE branch-cut inversion (7.9, 7.15)** |
| Adjoint / gradient | n/a | n/a | n/a | n/a | **exact adjoint rules (10.1)** |
| Compile-time planning / caching | none | none | none | none | **phase 5.13, query-cached, EBR plans** |
| Peer engines | internal | internal | none | none | **typed async hand-offs (10)** |

This table characterises typical documented behaviour of other systems for orientation only; it is not a benchmark and the LST is a design.

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally (affine, delay, rate, guards); false positives are impossible by construction, false negatives only cost fusion (the node still reaches rungs 1-2 by hash).
2. **Non-regular constraints** (constant affine coefficient, the same delay in window and argument, constant rate, ROC guards, relational parameter guards) are checked in *verify*, not encoded as back-references.
3. **A transform is a pair `(F, ROC)`**: no result leaves the engine without a `LapRoc`; the same expression with a different ROC is a different signal.
4. **A convention is never implicit**: every result carries its `LapConvention` (sidedness included); unlabelled rows are `E16074`, never assumed; the initial-value side is part of the request.
5. **The `0-` default keeps impulses**: `delta(t)` has transform `1` under `Uni0m` and `0` under `Uni0p`; conversions record the delta weights.
6. **ROC of a sum is a subset-guaranteed intersection** (`tight = 0`) until the pole set of the total is known; cancellations enlarge, they never shrink.
7. **Value theorems are guarded**: the final value needs `s F` analytic on `Re s >= 0` after exact cancellation; the Abelian direction never proves existence.
8. **Advances and non-transforms are refused**: `e**(a*s)` (`a > 0`), `s**n`, `sqrt(s)` as inverses of functions; `e**(t**2)`, `1/t` as signals; each with its reason.
9. **Numerical inversion states its method, parameters, `c`, working precision and error**; Stehfest in double precision is never run past `N ~ 16`; a contour method that deforms into `Re s < 0` requires the branch-continuation certificate; every numeric result is verified by a second method of a different family.
10. **Jump values are Bromwich midpoints**; Fourier-series methods converge to the midpoint and say so.
11. **Ill-posed inverses are regularised and labelled**, never closed-formed by guess; the regulariser and residual travel with the result.
12. **Catalog defects are repaired, not matched**: the 10 pipe-truncated mirror rows are regenerated from the forward row; disambiguation entries are never transform rules.
13. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
14. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog round trip** | for every pair row with concrete constants, `L^(-1){L f}` returns `f H` a.e. and the transform of the inverse reproduces `F` on the stated ROC, through a *different* rule set; failures block the tree build |
| **ROC algebra** | each rule of 7.7 against the defining integral on random catalog signals; cancellation cases (`tight`), empty two-sided intersections, scaling and Minkowski sums, Fourier-link legality at `0 in ROC` and at the boundary |
| **Mirror integrity** | every `MIR` leaf equals its forward row with sides swapped; the 10 truncated, 11 escaped-pipe, 1 bilateral and 1 empty-cell leaves are listed and regenerated; reverse-key collisions (17 extra among the 460 non-activation rows) give equal converted results |
| **Convention algebra** | `A -> C -> A`, `A -> D -> A`, `A -> E -> A` are the identity on text and on numeric values; delta weights pass the pairing stamp in every pair of conventions; derivative rule `0-` versus `0+` differ by the jump |
| **Property engine** | each wrapper rule vs the defining integral on random catalog signals; termination on adversarial wrapper stacks (deep affine, 16 nested s-shifts, delay-scale merges) within `ladder_budget`; confluence of delay and scaling after canonicalisation |
| **Existence** | `e**(t**2)`, `e**(e**t)`, `1/t` are `ProvenNone`; `2 t e**(t**2) cos(e**(t**2))` is **not** claimed non-existent (unproved) |
| **Value theorems** | guard certificates for stable, marginal, unstable and cancelled-pole cases; `sin`, `e**t`, `t` counter-examples; Abelian direction only with a proved limit |
| **Control** | exact Routh vs Durand-Kerner root counts for random integer polynomials up to degree 12; Hurwitz determinants agree with the array; epsilon and zero-row cases; delay stability boundary `a b = pi/2` |
| **ODE / PDE** | 39 + 21 worked families against RK4 / reference solutions; resonance; method of steps vs residue series for the delay equation; initial conditions at `0-` and `0+` |
| **Inversion (exact)** | PF vs residue route agree; delay switch at `t = a`; improper part gives the correct `delta^(k)` terms; essential singularities and infinite-pole series against closed forms |
| **Numerical inversion** | precision law of Stehfest (`digits_work = target + ceil(0.6 N)`) and GWR (`ceil(2.1 M) + 10`) measured over `N, M` ranges; branch-discipline detection (principal versus segment-cut programs); two-family agreement; discontinuity midpoint; matrix entrywise inversion |
| **Adjoint** | `<A x, y> = <x, A^* y>` for every operator of 10.1 (sampled, Bromwich-line, weighted-sum inversion, convolution, state space), finite-difference gradient check through an inversion with the stated precision |
| **Hand-offs** | each peer request/reply round trip is deterministic; a missed deadline skips an optional rung and raises `E16078` for a mandatory one; a peer SHA change invalidates exactly the dependent plans; cycle guard depth 2 with the IST and the FST; `sibling_hops_left` respected |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly; truncated catalog cells rejected by the generator |
| **Async ordering / determinism** | results independent of task completion order; speculative rung races resolve by the fixed rule of 12.6; inversion tables bit-reproducible across lane counts |
| **Incrementality** | editing one function invalidates only its LST/summary/plan/code (and callers on signature change); a rule patch invalidates only dependents; a default-sidedness change invalidates all convention-keyed plans |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Backprop engine (adjoint consumer): [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)
- Transform-Engine Core owner: [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) (sections 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0)
- Rule catalogs and containers: [`laplace-transforms.md`](./laplace-transforms.md), [`laplace-tree-container.md`](./laplace-tree-container.md), [`inv-laplace-transforms.md`](../inv-laplacian/inv-laplace-transforms.md), [`inv-laplace-tree-container.md`](../inv-laplacian/inv-laplace-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`gradient-tree-container.md`](../../calculus/grad/gradient-tree-container.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)
- Peer catalogs: [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md), [`limits.md`](../../calculus/limits/limits.md), [`series.md`](../../math/series/series.md), [`sequences.md`](../../math/sequences/sequences.md), [`residues.md`](../../calculus/residues/residues.md), [`functional-approx.md`](../../math/functional-approx/functional-approx.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`z-transforms.md`](../z-tranform/z-transforms.md), [`mellin-transforms.md`](../mellin-transform/mellin-transforms.md), [`hankel-transforms.md`](../hankel-transform/hankel-transforms.md), [`ode.md`](../../calculus/differential-equations/ode/ode.md), [`pde.md`](../../calculus/differential-equations/pde/pde.md)
- Peer shadow-tree engines and their compile phases / opcode blocks (all **PENDING CONVENTION**): derivative GST 5.5 (`0x70..0x7F`), integral 5.6 (`0x80..0x8F`), limits 5.7 (`0x90..0x9F`), series 5.8 (`0xA0..0xAF`), residues 5.9 (`0xB0..0xBF`), partial fractions 5.10 (`0xC0..0xCF`), sequences 5.11 (`0xD0..0xDF`), Fourier + inverse 5.12 (`0xE0..0xEF`), **Laplace + inverse 5.13 (`0xF0..0xFF`, this document)**, Z + inverse 5.14 (`0x0100..0x010F`), Mellin 5.15 (`0x0110..0x011F`), Hankel 5.16 (`0x0120..0x012F`), functional approximation 5.17 (`0x0130..0x013F`): [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md), [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)

## 18.6 Open items

1. **Reconciliations with the TEC instantiation row (FST 3.2)**: (a) `TecConvention` has no **sidedness / initial-value slot** (`0-` / `0` / `0+` / bilateral, Carson factor, kernel sign): this engine wraps it in `LapConvention`; a generic extension field would let the other engines (Z: one- versus two-sided, Mellin: strip choice) share it; (b) `TecSpace` (values 0..9) has **no exponential-order member**: this engine uses the reserved codes 16..22, which needs a per-engine range convention; (c) `TecRegion.lo/hi/strip_sigma` are defined for a frequency set and an analytic strip: for Laplace the intervals are intervals of `Re s` and `strip_sigma` is instantiated as the half-width around the imaginary axis (3.1); (d) `TecPeer` lacks a **Fourier** value (the FST is the owner), so this engine uses `15 = Fourier`; (e) the row lists only the unilateral kernel and a half-plane region (3.2).
2. **Request spellings** (`laplace`, `ilaplace`, `bilaplace`, `$lt`, `$solve_ode`), the `LstConfig.convention` field and the attribute `@lt_rule` are not in the convention documents (PENDING CONVENTION).
3. **Error registry row** for `E16071..E16078`, the **opcode block** `0xF0..0xFF`, the **phase number** 5.13, the **residue contour code 6** (Bromwich left arc, 10.3) and the **id banks** `0x0012` / `0x0013` have no registry entry.
4. **Permanent id map** (`laplace-id-map.md`, `laplace-regex*.csv` and `inv-` counterparts) is specified (6.8) but not generated.
5. **Chapter-level routes** (5.4) and the heuristic rule sub-classes are textual; the counts will move when the generator learns more idioms.
6. **Catalog defects found while computing** (not repaired here, since the catalogs and containers are not modified by this specification): (a) 10 `I:P02.C02` mirror leaves have a ROC cell truncated at an unescaped `|` (`Re(s) > |a|` stored as `Re(s) >`), 11 differ by escaped-pipe spelling of activation names, one bilateral row differs by escaping and one row (`abs(t)`) has an empty cell; (b) the **error bands overlap**: the forward container states `E8165..E8176` while the inverse container defines `E8173`, `E8174`, `E8180`; (c) 6 forward and 7 inverse duplicate-key groups are not marked as intentional; (d) 106 forward rows carry no ROC text (the ROC engine derives it).
7. **Method constants not in the catalog**: Zakian's weights and Gaver-Wynn-rho (the catalog has Gaver functionals and the Salzer / Stehfest acceleration, not the Wynn-rho variant) are named in 7.14 and delegated to the functional-approximation tree; no digit law is asserted for Zakian (not checked).
8. **Branch-continuation certification** of an arbitrary `F` program (the guard of 7.14) is specified by its observable tests (continuity along the contour, conjugate symmetry, two-parameter agreement); a **static** certifier from the singular-set analysis is not specified.
9. **`tight` ROC** for non-rational, non-meromorphic closed forms is `0` unless a singularity analysis exists; extending the pole-based proof to more families is open.
10. **ODE / PDE catalogs have no shadow-tree engine** in the current allocation; the classification of non-Laplace-solvable equations is read from their containers only.
11. **Parametric Routh-Hurwitz** returns inequality sets only as far as the solve engine decides them; high-degree symbolic parameter sets may stay `Unknown` (strict mode: `E16075`).
12. **Cost constants** (digit laws as heuristics for Talbot extended precision, precision multiplier, budgets, `inv_digits_max`) are design targets to be tuned by the benchmark plan.
13. **Cotangent convention** for complex outputs (`X_bar = dL/dRe + i dL/dIm`) is stated in FST 10.1 and must match the derivative GST's complex-gradient convention.
14. **LST-specific wire types** `LstInvRequest`, `LstInvReply`, `LstRegularRequest` (10.7) are proposals; the functional-approximation engine may define different ones.
15. **Delay-equation time solutions** beyond the method of steps and the Lambert-W residue series (neutral and distributed delays) are recognised only.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Forward catalog source | `laplace-transforms.md`, 1233 lines, SHA-256 `38afe961fbe79369066f1cc62c500f24f8dead7ceb1155986538a96b6f0febb3` |
| Inverse catalog source | `inv-laplace-transforms.md`, 1000 lines, SHA-256 `0294b6d02a166824ac46e7f5120309d78195637d7219a14bffa4d7274de10905` |
| Container files (for the automaton key) | `laplace-tree-container.md` SHA-256 `bf946fc7cf4bc60b0f61c15954fdde438c430c568525b9fc440e4d5f5059be46`; `inv-laplace-tree-container.md` SHA-256 `9e97837d568755c880c9313ff96d2dc1c4593dcda714f35f4b71b817fe14511c` |
| Catalog leaves | forward 1042 (778 rows + 264 rules), 22 chapters, 10 parts; inverse 920 (747 rows + 173 rules), 10 chapters, 7 parts; **1962 leaves, 32 chapters** (containers: 82 + 37 groups) |
| Route totals (section 5.4) | forward `TBL` 371, `NAM` 318, `PRP` 77, `ROC` 61, `CTL` 51, `ODE` 39, `TAU` 31, `CIR` 29, `STO` 24, `PDE` 21, `BRG` 20; inverse `MIR` 413, `TBL` 334, `CTR` 52, `NUM` 38, `REC` 33, `ILL` 26, `PRP` 24 |
| Rule leaves (sub-classes, heuristic) | 437: operator rewrite rules 61 forward + 32 inverse = 93; the others are guards / planner tables / recognition facts |
| ROC text markers | forward rows (778): half-plane 563, strip 88, `all s` 21, none 106 (39 ODE + 20 PDE + 29 circuit + 18 other); inverse rows (747): half-plane 580, strip 89, `all s` 21, left half-plane 1, none 56 |
| Activation tags (forward `NAM`, 318) | special-function causal 110, definition-only 85, piecewise-polynomial 50, erfc / Gaussian 47, rational trig 13, finite rational in `1/s` 7, fractional-order 6 |
| Mirror (`I:P02.C02`, 413) | 390 verbatim role-swapped forward rows (307 from the four activation chapters, 48 `F:P01.C02`, 12 `F:P02.C02`, 10 `F:P05.C01`, 9 `F:P03.C02`, 4 `F:P01.C03`); 23 other: 10 pipe-truncated ROC, 11 escaped-pipe activation names, 1 escaped bilateral row, 1 empty cell |
| Key collisions | forward: 1036 distinct keys over 1042 leaves (6 shared); inverse: 912 distinct over 920 (7 shared, 8 extra); reverse keys over the 460 non-activation forward rows: 443 distinct (17 extra); all 778 rows: 451 distinct (85 identical definition tags) |
| `RegexSet` capacity check | 1525 flat-matchable pair rows (778 + 747) vs `max_set_patterns` 4096 -> 1 shard; 437 rule leaves structural; 318 `named` leaves use `name-*` patterns only |
| Permanent-id plan | forward 22 chapters in 23 blocks `0x00..0x16` (`F:P06.C01` takes two); inverse 10 chapters in 12 blocks `0x00..0x0B` (`I:P02.C02`, `I:P05.C01` take two each); banks `0x0012` / `0x0013` proposed |
| Key check | `fnv1a("sin(w*t)/t") = 5c920f26`, the stored key of forward leaf 50 |
| Parser | `regen.parse` helper (read-only import) for both catalogs; classification, collision, mirror and ROC-marker scripts in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3, no third-party libraries; results quoted in sections 7, 10 and 17 (Stehfest exact weights with `Fraction`, Gaver-Wynn-rho in `Decimal`, fixed Talbot and Euler in complex double, RK4, Newton and Durand-Kerner roots) |

The route classification, the ROC markers and the rule sub-classes are **heuristic text classifications**, not semantic proofs; they exist to make the automatic-versus-bound split explicit and reproducible. Regenerate this record whenever either catalog changes (the SHA-256 values are embedded above).
