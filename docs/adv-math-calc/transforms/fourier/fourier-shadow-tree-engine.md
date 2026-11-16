# FOURIER SHADOW TREE (`FST`) — AST-ALIGNED FORWARD / INVERSE FOURIER-TRANSFORM TRAVERSAL, CONVENTION-AWARE REGEX-DRIVEN PAIR MATCHING, PROPERTY-REWRITE & DFT/FFT PLANNING, AND ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Fourier Shadow Tree (FST)**. It is the Fourier-transform analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST") and the sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST"), which is the finished model whose section numbering (1-19) and conventions are kept. The FST is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`FstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a Fourier transform can be requested (continuous, discrete, windowed / short-time, fractional, multidimensional, sine / cosine / Hartley, forward **and** inverse), **matches** each signal expression against **two root subtrees**: the **forward subtree** ([`fourier-tree-container.md`](./fourier-tree-container.md), 1513 leaves of [`fourier-transforms.md`](./fourier-transforms.md)) and the **inverse subtree** ([`inv-fourier-tree-container.md`](../inv-fourier/inv-fourier-tree-container.md), 1109 leaves of [`inv-fourier-transforms.md`](../inv-fourier/inv-fourier-transforms.md)), using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a technique ladder (table pair, linearity, property rewriting, distribution regularisation, periodic/discrete/FFT planning, windowing, contour / partial-fraction inversion, sibling-transform and numeric hand-offs) and produces **transform plans** whose every result carries a **convention**, a **result type** (function or distribution), a **region / space of validity**, an **exactness class** and a **verification stamp** (round trip, Parseval or test-function pairing).
- **NOTE**: The engine is split in two layers. The **Transform-Engine Core (TEC)** — convention registry, property application engine, pair lookup, composite recognition, distribution typing, region/space tracking, stamps — is specified here **once** (sections marked `[TEC]`: 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0) and is **shared by reference** by the Laplace, Z, Mellin and Hankel shadow-tree engines ([`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md)), which instantiate it with their own kernel (table in 3.2). The **Fourier-specific layer** (DFT/FFT planning 7.8, sampling 7.9, windows 7.10, inversion by Dirichlet/Gibbs policy 7.11, multidimensional 7.12) is the rest.
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing the two catalogs with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (Simpson quadrature, direct DFT, exact Gaussian-integer arithmetic, test-function pairing); **nothing in this specification was compiled or run** beyond those checks.
- **NOTE**: The route columns of section 5.4 (`TBL`, `DST`, `NAM`, ...) are a **chapter-level classification** of catalog entries (with *computed* marker counts), not a semantic proof (same status as the `class` column of the GST and IST). Soundness never rests on them: every closed form is stamped (section 8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 1693 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `a233d5867e2c...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, calls into `$std::signals`, `$std::advmath` and `$std::math`. Somewhere a **spectrum** is requested: `fourier(f, t, w)` of a symbolic signal, `ifourier(F, w, t)` of a symbolic spectrum, `fft(x)` of a sampled one, a windowed or short-time spectrum, a multidimensional k-space transform, a sine/cosine/Hartley transform, a fractional or linear-canonical transform, a spectral PDE step (`fft -> multiply by symbol -> ifft`). Evaluating that dynamically (a general-purpose symbolic integrator or a default FFT call at every use) costs search time at run time, repeats symbolic work, silently mixes **normalisation and sign conventions**, loses the distinction between **functions and distributions** (`F{1} = 2*pi*delta(w)` is not a function), and returns numbers without an aliasing or leakage statement. A **compile-time shadow tree** does the matching, convention alignment, property rewriting and algorithm selection *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a closed-form spectrum with its convention and region, a distribution with its singular support, or a transform program (algorithm, length, window, exactness, error target).

The defining differences from the integral and derivative engines:
1. **A transform is a pair, and the catalog is stored in several conventions.** The same pair reads `2*a/(a**2 + w**2)` (angular, non-unitary), `2*a/(a**2 + w**2)/sqrt(2*pi)` (unitary) or `2*a/(a**2 + 4*pi**2*xi**2)` (ordinary frequency). The engine therefore **plans conversions** (7.2) as first-class operations, with exact rules for the Dirac delta, homogeneous kernels and the principal value.
2. **The result type is part of the answer.** Closed forms are *functions* (`Gaussian`, `Lorentzian`) or *distributions* (`delta`, `delta'`, `P.V. 1/w`, comb). Products and convolutions of distributions are only sometimes defined, so the type algebra of 7.6 is carried through every rule.
3. **Existence is a lattice of spaces.** `L1`, `L2`, tempered `S'`, regularised (Abel / Gauss limits), measures, periodic and sequence spaces (7.7): the same expression can be transformable in one and not in another.
4. **Forward and inverse are one engine with two root subtrees.** The inverse subtree mirrors the forward one (447 of the 507 `Inverted Catalog Pairs` leaves are verbatim role-swapped copies of forward rows, *computed*, 5.4), so inverse pair lookup is a **reverse-key** lookup in the forward perfect hash, and every plan is **stamped by the opposite direction** (round trip).
5. **The discrete case is an algorithm-selection problem** (DFT length, radix, Rader/Bluestein, real/symmetric packing, exactness), not a table lookup.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong spectrum** | every closed form is stamped by round trip, Parseval or test-function pairing before publish; convention, type, region and exactness travel with it (7.2, 7.6, 8.4) |
| 2 | **Convention-correct** | one convention registry with automatic, exactly-scaled conversion between catalog rows and requests; no silent `2*pi` (7.2) |
| 3 | **Fast** | exact `O(1)` perfect-hash lookup (forward and reverse key) first; regex only for fusion/family/text patterns; cost-ordered ladder; FFT plans cached by `(N, kind, norm)` (6, 7, 9) |
| 4 | **Honest about types and spaces** | `TecValueType` (function / distribution / measure / series) and `TecSpace` (L1, L2, tempered, regularised, ...) on every result; undefined distributional products are `E16062`, never a guess (7.6, 7.7) |
| 5 | **Low compute** | hash-consed CSE of signals, memoized transform DAG, real/Hermitian/pruned FFT, fused FFT-multiply-IFFT, shared twiddle tables, hoisted plans (9) |
| 6 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 7 | **Exhaustive** | every transform-requesting construct class in 5.1 is handled; every one of the 76 chapters (53 forward + 23 inverse) is bound in 5.4 |
| 8 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16061..E16068`; budgets on every search loop (7.1 termination guard) |
| 9 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic PRNG seeds for sample points, no completion-order dependence, bit-reproducible FFT plans (12.6) |

## 1.3 Where the FST sits

New compile phase **5.12 "Fourier Shadow"** (**PENDING CONVENTION**: phase number from the cross-engine allocation) after *borrow / lifetime checking* (phase 5) and before *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, shapes, constants and array lengths known) and runs again after monomorphization for generic functions (one FST per instantiation, like VIR). It **needs the derivative GST** (property proofs, `f'` for the integration/derivative routes, parameter derivatives) and the other peers of section 10, and is *needed by* the GST in one direction: the **adjoint rules** of 10.1 (the gradient of a transform output is the opposite-direction transform with exact scaling).

| # | Phase (compilation-engine section 1.4) | FST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types, constants, array lengths `N`, `$const` values, parameter ranges |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to `$param` fields or buffers read by a transform) |
| 5.5 | Gradient Shadow (GST) | peer: derivative and adjoint plans |
| 5.6 | Integral Shadow (IST) | peer: defining integrals, Fourier-type integral requests |
| 5.7 / 5.8 / 5.9 / 5.10 / 5.11 | Limits / Series / Residues / Partial-fractions / Sequences shadows | peers (10.3-10.6) |
| **5.12** | **Fourier Shadow (this spec; forward + inverse)** | **build FST, match pairs, align conventions, rewrite properties, plan DFT/FFT, verify** |
| 5.13 / 5.14 / 5.15 / 5.16 | Laplace / Z / Mellin / Hankel shadows | sibling transforms on the shared TEC (10.8) |
| 5.17 | Functional-approximation tree | peer: numeric methods, regularised inversion |
| 6 | Decorator/macro expansion, monomorphization | re-key FST per instantiation |
| 7 | VIR construction | consumes the plan: emits `ft.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted closed forms and FFT kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `FT_*` ops (opcode block `0xE0..0xEF`, 12.5) and FFT kernels |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    FST["Fourier Shadow Tree<br/>(SoA, same ids)"]
    FT["Forward subtree<br/>(1513 leaves, PHF)"]
    IT["Inverse subtree<br/>(1109 leaves, PHF + reverse key)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Technique ladder<br/>(plan + cost model + conventions)"]
    PEERS["Peer engines<br/>deriv GST / IST / residue / PF / limits / series / func-approx / Laplace, Z, Mellin, Hankel"]
    PLAN["FstPlan<br/>(closed form + convention + type + region + stamp, or FFT program)"]
    VIR["VIR ft.* / Tier-1..3 JIT"]

    SRC --> AST --> FST
    FT <--> FST
    IT <--> FST
    RX <--> FST
    FST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "FST" adds on top of existing pieces

| Existing piece | What it already provides | What the FST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel transform-oriented annotation tree (request kind, direction, convention, space, region) |
| Fourier Tree / Inverse Fourier Tree (containers) | rule lookup by head/shape, rule programs, `FourierEmitter` / `FFTFallback`, `InvFourierEmitter` / `IFFTFallback` (Dirichlet midpoint and Fejer policy) | the **traversal that asks the right question for every node**, the convention registry, the property rewrite engine, composite recognition, distribution typing, DFT/FFT planning, inverse selection, cross-engine hand-offs, verification |
| Derivative GST | derivative and adjoint plans | property proofs, `f'` for integration-route spectra, **exact adjoint rules** for transform outputs |
| Integral Shadow Tree | defining integrals | the FST answers the IST's `TransformRequest` kinds 1 and 2 ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) and calls the IST for the defining integral on a table miss |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **signal-pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **FST** | Fourier Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *signal-region* node |
| **TEC** | Transform-Engine Core: the convention / property / pair / composite / distribution / region / stamp layer shared with the Laplace, Z, Mellin, Hankel engines |
| **Request** | A node asking for a transform: direction (`Forward`/`Inverse`), kind (continuous 1-D, n-D, radial, sine/cosine/Hartley, Fourier series, DTFT, DFT, STFT, fractional, LCT, CZT, NUFFT, windowed estimate), variables, convention, wish (`Symbolic`, `Numeric`, `Both`), tolerance |
| **Signal region** | The sub-DAG below a request: all nodes that depend on the transform variable(s) (`t`, `x`, `n`, or `w`, `k`, `nu` for the inverse). Only region nodes get an `FstNodeHot` record |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `V/C/L/Q/R/E/G/H/W/D/P/T/...`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (shifted/scaled/modulated catalog function, product with a window, sum of catalog terms, convolution) as one catalog leaf or one property chain |
| **Convention** | The triple (normalisation exponent `a`, kernel scale/sign `b`, frequency kind) of 7.2; catalog labels A-E; for the DFT a `DftNorm` |
| **Property chain** | A sequence of peeled wrappers (shift, scale, modulation, derivative, ...) applied around a table pair; a rewrite derivation with a termination measure (7.3) |
| **Pair** | A time/spectrum equation `f(t) <-> F(w)` stored as a catalog row; forward lookup keys the left side, reverse lookup keys the right side |
| **Result type (`TecValueType`)** | `Function`, `Distribution`, `Measure`, `Series` (comb of deltas / Fourier series coefficients) |
| **Space (`TecSpace`)** | Function space in which the transform was shown to exist: `L1`, `L2`, `Tempered`, `Regularised`, `Measure`, `Periodic`, `Sequence`, `Formal` |
| **Technique ladder** | Fixed cost-ordered list of techniques (7.1); each rung either returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`FstPlan`)** | Execution-ready description: closed-form program or transform (FFT) program, convention, type, region, exactness, stamp |
| **Stamp (`TecStamp`)** | Verification evidence: `Tabulated`, `RoundTrip`, `Parseval`, `Pairing`, `Quadrature`, `Symmetry`, `ProvenNone`, `Unverified` (8.4) |
| **Exactness (`FstExact`)** | `Symbolic`, `ExactRing` (bit-exact integer / cyclotomic arithmetic), `ExactConv` (integer convolution by NTT + CRT), `Float` with a stated error bound |
| **Summary (`FunctionFstSummary`)** | Interprocedural abstraction of a function used as a signal or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `FST` annotation arrays, (2) `FunctionFstSummary`, (3) one `FstPlan` per request, (4) emitted code (VIR / bytecode / FFT kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: FstDir : u8 { Forward = 0, Inverse = 1 }

$enum: FstReqKind : u8 {
    None = 0, Cont1D = 1, ContND = 2, Radial = 3,                 # Radial: handed to the Hankel peer after reduction (7.12)
    Sine = 4, Cosine = 5, Hartley = 6,                            # one-sided kernels on (0, inf)
    FourierSeries = 7, Dtft = 8, Dft = 9, DftND = 10,             # periodic / sequence / finite-length
    Stft = 11, Fractional = 12, Lct = 13, Czt = 14, Nufft = 15,
    Windowed = 16,                                                # spectral estimate with a window (periodogram, Welch)
    GroupFt = 17,                                                 # Z/N, Boolean cube, finite abelian groups
    Property = 18                                                 # a stand-alone theorem request (Parseval, Plancherel, Poisson sum)
}

$enum: FstNodeKind : u8 {
    Constant   = 0,   # no dependence on the transform variable set: factors out (linearity)
    Signal     = 1,   # depends on a transform variable
    Parameter  = 2,   # depends on a $param field / requested parameter, not on the variable
    PiecewiseF = 3,   # abs, sign, max, min, rect, ternary, floor: split at breakpoints / recognised as W-class
    Discrete   = 4,   # integer-indexed sequence x[n] or finite array (DFT path)
    Distribution = 5, # delta family, comb, Heaviside, principal value, homogeneous kernels
    Periodic   = 6,   # known-period signal: Fourier series / comb spectrum
    Opaque     = 7    # foreign / unknown callee without summary: needs @ft_rule or numeric fallback
}

$enum: FstMatchSource : u8 {
    None = 0, PhfExact = 1, PhfReverse = 2, RegexFusion = 3, RegexText = 4, NamedClass = 5, Structural = 6, UserRule = 7,
    Handoff = 8,          # result came from a peer engine (residue, PF, series, sibling transform, integral)
    Numeric = 9           # FFT / quadrature program, flagged
}

$enum: FstTechnique : u8 {                       # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, AffineArg = 2, Modulation = 3, Derivative = 4, ProductConv = 5, Duality = 6, Symmetry = 7,
    Periodic = 8, Special = 9, Discrete = 10, Window = 11, Distribution = 12, Contour = 13, PartialFractions = 14,
    Sibling = 15, Integral = 16, Numeric = 17, None = 255
}

$enum: FstExact : u8 { Symbolic = 0, ExactRing = 1, ExactConv = 2, Float = 3 }
$enum: FstWish : u8 { Symbolic = 0, Numeric = 1, Both = 2 }
$enum: FstAlgo : u8 {                            # DFT/FFT algorithm family, 7.8
    Direct = 0, Codelet = 1, Radix2 = 2, Radix4 = 3, SplitRadix = 4, MixedRadix = 5, GoodThomas = 6, Winograd = 7,
    Rader = 8, Bluestein = 9, RealPack = 10, FourStep = 11, Nufft = 12, Ntt = 13, Pruned = 14
}

$enum: FstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, Real = 16, Even = 32, Odd = 64, Hermitian = 128,
    Causal = 256, CompactSupport = 512, Bandlimited = 1024, FromText = 2048, HasSingular = 4096, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: FstNodeHot {
    u32 rule;            # forward or inverse tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # FstNodeKind
    u8  match_source;    # FstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # FstFlag bitset
    u8  technique;       # FstTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: FstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 base_node;       # catalog-function node under a property chain (the matched pair)
    u32 chain_head;      # first wrapper of the property chain (7.3)
    u16 guard_note;      # DomainGuard id from the tree, if any
    str note;            # human-readable match/ladder trace (--emit=ft-trace only)
}
```

## 3.1 `[TEC]` Convention, region, stamp, result — the TEC types

```vetra
$enum: TecSpace : u8 { Unknown = 0, L1 = 1, L2 = 2, L1L2 = 3, Tempered = 4, Regularised = 5, Measure = 6, Periodic = 7, Sequence = 8, Formal = 9 }
$enum: TecValueType : u8 { Function = 0, Distribution = 1, Measure = 2, Series = 3 }
$enum: TecStampKind : u8 { Unverified = 0, Tabulated = 1, RoundTrip = 2, Parseval = 3, Pairing = 4, Quadrature = 5, Symmetry = 6, ProvenNone = 7 }
$enum: TecFreqKind : u8 { Angular = 0, Ordinary = 1, Wavenumber = 2 }      # w, xi, k (k = angular, spatial variable)
$enum: TecDftNorm : u8 { Backward = 0, Ortho = 1, Forward = 2 }             # forward scale s = 1, 1/sqrt(N), 1/N

$struct: TecConvention {   # kernel e**(i*cb*w*t), scale sqrt(abs(cb)/(2*pi)**(1-ca)) forward, sqrt(abs(cb)/(2*pi)**(1+ca)) inverse (7.2); (ca, cb) are the catalog's Mathematica (a, b)
    i8  ca;                # normalisation exponent a: 1: (1, 1/(2*pi)) non-unitary; 0: unitary; -1: (1/(2*pi), 1)
    f64 cb;                # kernel scale/sign b: -1 angular minus (catalog A, C); +1 angular plus (D); -2*pi ordinary frequency (B); general (E)
    u8  freq;              # TecFreqKind
    u8  label;             # 0 A, 1 B, 2 C, 3 D, 4 E (catalog labels of fourier-transforms.md P06.C01)
    u8  dft_norm;          # TecDftNorm, used when the request is discrete
}

$struct: TecRegion {       # frequency/time set where the result is valid, plus the parameter guards and the analytic strip
    $arr[f64] lo; $arr[f64] hi; $arr[u8] open_lo; $arr[u8] open_hi;    # sorted disjoint intervals; excluded points (w = 0 for 1/w) are the gaps
    $arr[u32] guard_nodes;         # parameter guards (Re a > 0, a > 0, T > 0) as AST/predicate nodes
    f64 strip_sigma;               # analyticity half-width of F (exponential decay rate of f); 0 = real line only, +inf = entire (compact support)
    f64 support_lo; f64 support_hi;# support hull of the result (Paley-Wiener bookkeeping); -inf/+inf when unbounded
    u8  branch;                    # 1: result uses a principal branch (sqrt(pi/a), e**(i*pi/4) for complex/negative a)
}

$struct: TecStamp {
    u8  kind;              # TecStampKind
    u8  n_points;          # sample points / test functions used (0 unless Quadrature/Pairing)
    f64 max_rel_err;       # worst observed relative error of the check
    u32 peer_plan;         # peer plan handle used (inverse plan for RoundTrip, derivative plan, ...), 0 = none
    u64 seed;              # deterministic seed (node id, plan hash) for sample points / test-function parameters
}

$struct: TecResult {
    u32 expr;                       # handle of the closed-form expression (0xFFFFFFFF for numeric-only)
    TecConvention conv;             # convention the expression is written in
    u8  value_type;                 # TecValueType
    u8  space;                      # TecSpace in which existence was shown
    TecRegion region;
    u32 singular_set;               # handle: sorted singular support of a Distribution result (points, orders) or 0
    u8  exact;                      # FstExact
    f64 err_bound; u8 err_is_rigorous;   # numeric/FFT results: bound and whether it was proved
    TecStamp stamp;
    $arr[FstStep] trail;            # technique trail (deterministic order)
}

$struct: FstStep {                  # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;      # status: 0 applied, 1 reduced, 2 handoff, 3 passed
    u32 child_request;              # request id of the reduced sub-request (or 0)
}

$struct: DftPlanInfo {              # attached to Discrete results (7.8)
    u32 n; u8 algo; u8 real_input; u8 sym; u8 norm; u32 pad_to; u64 cost_estimate; u8 exact; u32 twiddle_table;
}

$struct: FstPlan {
    u64 plan_hash;                  # content hash of (def, request, wish, tol, convention, rules_sha_fwd, rules_sha_inv, O-level)
    u8  dir;                        # FstDir
    u8  req_kind;                   # FstReqKind
    u32 n_results;
    $arr[TecResult] results;        # post-order; the last one answers the request
    $arr[DftPlanInfo] dft;          # one per discrete sub-request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: FunctionFstSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  signal_class;               # if the function is used as a signal: class tag (6.3)
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST and IST: all FST arrays are *parallel arrays over region-dense indices*. The build step assigns each signal-region node a dense index (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region), so memory scales with the sum of signal sizes, not with the AST. `FstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `TecResult` records are sparse (one per request plus one per reduced sub-request).

## 3.2 `[TEC]` What the sibling engines share

The following are **normative for all five transform engines** (Fourier, Laplace, Z, Mellin, Hankel) and referenced by section number instead of being redefined: the types of 3.1 (`TecConvention`, `TecSpace`, `TecValueType`, `TecRegion`, `TecStamp`, `TecResult`), the convention registry and conversion algebra (7.2), the property application engine and its termination argument (7.3), pair lookup in forward and reverse keys (7.4, 6.9), composite recognition (7.5), distribution typing (7.6), region/space propagation (7.7), the verification contract (8.4), the transform cost units (9.4) and the hand-off protocol (10.0). A sibling engine supplies only the **instantiation row** below plus its **extension records** (the sibling documents now exist; the rows below were rewritten after reading their sections 3 and 18.6, and state what the core is adequate for and where it is not; all type names remain **PENDING CONVENTION**).

| Engine | Kernel (TEC `kernel` slot) | TEC `region` meaning | TEC `space` set | Inversion rule | Adjoint rule (10.1) | Discrete analogue |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Fourier** (this) | `e**(i*b*w*t)`, scale `sqrt(abs(b)/(2*pi)**(1-a))` | frequency set + analytic strip `abs(Im w) < sigma` | L1, L2, Tempered, Regularised, Measure, Periodic, Sequence | Fourier inversion (L1 / L2 / pointwise Dirichlet midpoint) | `(2*pi)**a` times the inverse | DFT / DTFT / Fourier series |
| Laplace / inverse Laplace | `e**(-s*t)` on `t >= 0` (unilateral, default side `0-`) **and** on `t in R` (bilateral) | `LapRoc`: an interval of `Re s` (right half-plane, left half-plane, strip, entire, empty); `TecRegion.strip_sigma` = half-width of the strip around the imaginary axis, `min(-sigma_lo, sigma_hi)` when the axis lies in the ROC, else `0` | `TecSpace` has no exponential-order member: codes `16..22` (`LapSpace`: exponential order, absolutely convergent, weighted L2, measure, causal distribution, bilateral strip, formal) | Bromwich contour plus the closed ladder (table, property, partial fractions, residues, branch cut, numerical) | explicit rules per operator: sampled kernel conjugate-transposed, Bromwich-line operator `2*pi*e**(-c*t)` times the Fourier inverse; `1/(2*pi*i)` absorbed by `ds = i*dw` | Z transform via `z = e**(s*T)`; Fourier-series inversion family (Dubner-Abate, Euler, de Hoog) |
| Z / inverse Z | `z**(-n)` on `n in Z` or `n >= 0`; generating-function variable `w = 1/z` | annulus `r_in < abs(z) < r_out` **with the support hull** `[n_lo, n_hi]` and the two exceptional points `z = 0`, `z = inf` (`ZRoc`); `TecRegion.lo/hi` carry the radii, `strip_sigma = 0.5*ln(r_out/r_in)` (log half-width) | `Sequence` (exponential order both ways), `Periodic`, `Formal`, `Unknown` | Laurent coefficient extraction on a circle in the annulus (unique only once the annulus is fixed) | **conjugate-transposed** (Hermitian) Vandermonde `A^H[n,k] = conj(z_k)**(-n)`; time-reversed filter `H(1/z)`; opposite sampler | DTFT on `abs(z) = 1`; DFT at roots of unity; CZT on spirals |
| Mellin | `x**(s-1)` on `(0, inf)`; offset and reflected forms in `MelConventionExt` | **one strip `(alpha, beta)`** of `Re s` (`MelStrip`, never a union, not centred); `strip_sigma = (beta - alpha)/2` derived for TEC consumers only; the strips combine by intersection / Minkowski sum / affine image, **not** by `min(strip_sigma)` | `L1` (weighted), `L2` (Plancherel line `c`), `Regularised`, `Measure`, `Formal`; `Tempered` unused; **continuation is an attribute of a result** (`MelRegionExt.cont`), not a `TecSpace` | line integral `Re s = c` chosen inside a stated strip (the same symbol has different inverses on different lines) | Hermitian: with `<f, h> = integral conj(f) h x**(2c-1) dx` and `<F, G> = integral conj(F) G dt`, `M_c^* = 2*pi * M_c^(-1)`; the bilinear pairing gives the transposed kernel | log-grid DFT (numerical) and Dirichlet series (arithmetic); **one root subtree** (no inverse catalog) |
| Hankel | `A_f*J_nu(c*k*r)*r` on `(0, inf)`, `c = cb > 0`; weight `r dr` (symmetric) or `sqrt(k*r) dr` (asymmetric) | `k > 0` plus the **centred, even** analyticity strip of `k**(-nu) F_nu(k)`: the core's `min(strip_sigma)` is adequate; validity is order-dependent: the transform needs `Re nu > -1`, the pointwise inversion needs `nu >= -1/2` (Plancherel `nu > -1`) | `L1(r dr)`, `L2(r dr)`, `L1L2`, `Tempered` (radial / the Zemanian dual of `H_nu`), `Regularised` (Abel), `Measure` (**ring** measures `delta(r - a)/r`), `Formal`; `Periodic` / `Sequence` replaced by the grid spaces of the finite Hankel transform | the involution `H_nu^(-1) = H_nu` with convention constants (`A_i = cb**2/A_f`), same order on both sides; **no inverse catalog** | `T^* = (A_f**2/cb**2) T^(-1) = (2*pi)**(2*ca) T^(-1)` **in the weights `r dr`, `k dk`**; self-adjoint only for the unitary conventions (`ca = 0`) | quasi-discrete / Baddour-Chouinard DHT on **Bessel-zero grids**, finite Hankel / Fourier-Bessel series, **FFTLog** on a geometric grid |

**What the core is adequate for, and the extension records.** Adequate as written for **all five**: pair lookup (7.4, 6.9), the property rewrite system and its termination argument (7.3), stamps (8.4), cost units (9.4) and the hand-off protocol (10.0); for Hankel also the scalar `strip_sigma` with its `min` combination (8.1). Not sufficient alone; each sibling attaches an **extension record** to every `TecResult` (by result slot) and the core contracts above apply to the record together with the `TecResult`:

| Sibling | Extension records | Where defined | What the core slot cannot express |
| :--- | :--- | :--- | :--- |
| Laplace | `LapConvention` (wraps `TecConvention`), `LapSpace` (codes 16..22), `LapRoc`, `LstResult` | laplace 3.1, 3.2, 18.6 item 1 | sidedness and initial values (`0-`, `0`, `0+`, bilateral), Carson factor, kernel sign, variable spelling; exponential-order spaces; an interval of `Re s` with left / strip / entire / empty cases and a `tight` flag; `TecPeer` Fourier value 15; the row listed only the unilateral kernel and a half-plane ROC |
| Z | `ZConvention`, `ZRoc`, `ZRegion`, `ZRat`, `ZstResult` | z 3.1, 3.2, 18.6 items 3, 10 | `z` versus `w = 1/z`, side, exponent sign, DTFT sign, sampling period `T`, **no normalisation constant**; annulus plus support hull plus the points `z = 0` and `z = inf`; the **duality rung (7.3 rung 7) is not instantiated** (its role is played by time reversal `z -> 1/z` and the reverse index); the adjoint is the conjugate-transposed Vandermonde, not the plain transpose |
| Mellin | `MelStrip`, `MelRegionExt`, `MelConventionExt`, `MelPole` | mellin 3.2, 3.3, 18.6 item 1 | an asymmetric strip `(alpha, beta)` (`min(strip_sigma)` is invalid for it); kernel offset and the unitary line; Hermitian adjoint weights `x**(2c-1)` and the factor `2*pi`; continuation as an attribute; one root subtree |
| Hankel | `HanOrder`, `HanWindow`, `HanRegionExt`, `HanConventionExt`, `HstDhtPlan` | hankel 3.2, 3.3, 18.6 items 1-2 | the order `nu` (a second scalar with its own algebra and validity thresholds), the power-law window and r-side exponents (`alpha_r0`, `beta_rinf`), the weight convention (symmetric / asymmetric, radial dimension), the weighted adjoint; radial atoms |

**Reserved per-engine ranges (resolves the sibling requests).** `TecSpace` values `0..9` are the core's; **`16..22` are reserved to the Laplace engine (`LapSpace`)**; the other siblings need no further member (Z uses `Sequence`, `Periodic`, `Formal`; Mellin and Hankel use the core set); `10..15` and `23..255` stay unallocated. `TecPeer` gains the value **15 = Fourier** (10.0). A convention record that is not `TecConvention` registers in `TecConventionRegistry` (7.2) under an engine-kind tag. The core's **delta-scaling table (7.2) is Cartesian**; radial atoms (`delta(k - a)/k`) scale with `c**(-2)` and follow the Hankel atom table (hankel 7.2). The **mirror-integrity check (8.4 item 6) applies only to engines with an inverse catalog** (Fourier, Laplace, Z); Mellin and Hankel check on one tree through a strip-aware / involution reverse index.

**Permanent-id bank table (normative; reconciles the engines' proposals).** The id word is `word32 = bank << 16 | pid` (6.8). The text of the derivative id map reserves `0x0000` for the derivative catalog (`derivatives-id-map.md`: `0x0001..0xFFFE` are future banks); several engine texts also said `bank = 0x0000` for their own core catalog, which collides, so every engine takes its own bank:

| Bank | Engine | Note |
| :-: | :--- | :--- |
| `0x0000` | derivative GST | fixed by `derivatives-id-map.md` |
| `0x0001` | integral | allocated here (its text still reads `0x0000`) |
| `0x0002` | limits | allocated here (limits text updated) |
| `0x0003` | series | allocated here (series text updated) |
| `0x0004` | residues | allocated here (residues text updated) |
| `0x0005` | partial fractions | allocated here (its text still reads `0x0000`) |
| `0x0006` | sequences | allocated here (its text still reads `0x0000`) |
| `0x0007` | functional approximation | allocated here (its text still reads `0x0000`) |
| `0x0010` / `0x0011` | Fourier forward / inverse | as proposed in 6.8 |
| `0x0012` / `0x0013` | Laplace forward / inverse | as proposed |
| `0x0014` / `0x0015` | Z forward / inverse | as proposed; no clash with Laplace |
| `0x0016` / `0x0017` | unallocated | reserved for later transform catalogs |
| `0x0018` | Mellin | as proposed |
| `0x0019` | Hankel | as proposed |

The four engine documents whose text still reads `0x0000` (integral, partial fractions, sequences, functional approximation) were outside the scope of this reconciliation pass and must take the bank of this table when next edited; until then this table is the normative source (**PENDING CONVENTION**: no registry entry exists for banks).

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes; assign `node_kind` relative to each request's variable set; `height`; hash-cons id; canonicalize | per function | FST skeleton, `ExprDag` view |
| B | **Match** | For each signal-region node: forward PHF (or **reverse** PHF for inverse / dual) -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Region** | Existence space (L1/L2/tempered/...), singular set, support hull, symmetry flags (`Real`/`Even`/`Odd`/`Hermitian`/`Causal`/`CompactSupport`/`Bandlimited`), convention of each matched row, sampling/aliasing facts for discrete requests | per request (interval arithmetic + peer limit queries) | `TecRegion`, `TecSpace`, flags |
| D | **Plan** | Technique ladder with cost model and budgets (7, 9): convention alignment, property chains, distribution typing, DFT/FFT algorithm selection, reduced sub-requests, hand-offs | per request (tasks) | `FstPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): round trip through the opposite direction, Parseval, test-function pairing, sampled quadrature | per result | stamped `TecResult`s |
| F | **Emit** | Instantiate rule programs through `FourierEmitter` / `InvFourierEmitter` (container section 9) and FFT planners into VIR / bytecode / kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` closed form unless `FstConfig.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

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
            if is_request(n): open_request(n)     # records direction, var(s), convention, wish, tol; marks its signal sub-DAG as region
```

- **No recursion** (deep generated signals cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`. Equal sub-expressions get one id: the basis for CSE (9.3), the memoized transform DAG (`FstMemoCache`) and the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the container's key32, the FNV-1a of the whitespace-free catalog expression, *checked* against the stored keys `e4fb9371` (Linearity) and `e72fd38e` (Time Shifting)): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `sec/csc/cot/sech/csch/coth -> reciprocal`, `sinc_norm(y) -> sin(pi*y)/(pi*y)` and `sinc(y) -> sin(y)/y`, `delta(c*t) -> delta(t)/abs(c)` (c constant, nonzero), `H(c*t)` -> `H(t)` or `H(-t)` by the sign of `c`, `rect(t/T)`/`tri(t/T)` kept as call heads, associative-commutative operands sorted by hash-cons id. Catalog and program text pass through the same canonicalizer, so `exp(-a*t**2)` and `e**(-a*t**2)` are one key.
- **Variable sets and roles**: a request names its transform variable(s) `V = {t}` (or `{x1, ..., xn}`, or the sequence index `n`, or the group element) and the frequency variable `w` (a **fresh bound variable**: SSA renames it, so it cannot be captured). A node is `Signal` if it depends on a member of `V`; `Parameter` if it depends only on other varying symbols (a `$param` field, `a`, `T`, `w0`); `Constant` otherwise. Recomputed per request. For an **inverse** request the roles swap: the spectral variable is `V`, the output variable is fresh.
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `x#k`.

## 4.3 Statements and assignments

| Source form | FST handling |
| :--- | :--- |
| `X <- fourier(f, t, w);`, `X = ...;`, `e -> X;`, chained `a <- b <- e;` | one definition `X#k := request`; the plan result is bound to `X#k`; later uses of `X#k` as a signal constant are `Constant` |
| `(Xa, Xb) <-- (fft(a), fft(b))`, `-->` | arity-checked parallel definitions; independent tasks sharing CSE and one FFT plan when lengths/kinds agree (batch plan) |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `S += fft(...)`, `++ / --` | desugared to `S#k+1 := S#k op request`; `++`/`--` are `Discrete` |
| `+++` cumulative sum | `Discrete` path; a cumulative sum of a spectrum is a Dirichlet-kernel multiplication in the dual domain (catalog `Dirichlet kernel`) |
| assignment into a place (`A[i] <- fft(row)`) | request hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time (closed form, or exact DFT for small `N`) when its inputs are constants; the value is folded |

## 4.4 Control flow

| Construct | FST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside a signal** | `PiecewiseF`: pieces are matched against the window class `W` first (`rect`, `tri`, indicator of an interval, one-sided `H`); otherwise the planner splits at the predicate boundary (solve-engine hand-off), transforms each piece with its own sub-request (finite pieces are entire functions of `w`) and sums by linearity |
| `$if` **around** a request | the request is planned once per branch; both plans are cached; the runtime picks one |
| `$switch` / `$match` on the signal | arm-wise split as for `$if`; arms with unreachable guards are dropped |
| `$loop`, `$for`, `$while`, for-each containing a request | **loop-invariant signal** (hash-cons id independent of the loop variable and loop-carried state): the request is hoisted and planned once; **loop-variant** signal with the loop variable as a parameter: planned once as a *parametric* request `X(w; p)`, closed form in `p` if one exists (`fourier(exp(-k*t**2), t)` per `k`), else a **batched** transform over the parameter vector; loop-carried signal: per-iteration plan only. A `$for` over frames that slices, windows and transforms (`x[m*H : m*H + L] * g -> fft`) is **fused to an `Stft` request** with hop `H` (7.10) |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan |
| `$yld` generators | a request inside a generator is planned once; each resume re-evaluates with new data (streaming FFT blocks, overlap-add state kept in the plan) |
| `$try / $catch / $finally`, `$defer` | `FstError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time (the plan stores the error) unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; spectral pipelines `fft -> symbol multiply -> ifft` are recognised as one **spectral operator** (11.1); no transform crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is a signal:
1. *Intrinsic / library signal* with a catalog leaf (`exp`, `sin`, `rect`, `sech`, `erf`, `J0`, `Gamma`, window constructors, distributions `delta`, `H`, `comb`) -> matched by section 6 (`PhfExact`, `PhfReverse` or `NamedClass`).
2. *User function used as a signal* `fourier(f, t)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget`, else summarized (`FunctionFstSummary`): a body with control flow becomes a `PiecewiseF` signal, a body with loops/mutation/foreign calls becomes `Opaque`.
3. *Recursive function (SCC)* -> no finite expression: `Numeric` request with the call as the sampled kernel (FFT of samples); summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@ft_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the numeric ladder (7.14) flagged `Numeric`, else error `E16061`.

**Classes (`$cls`).** `$param[...]` fields (and `$pbuf`, `$preg`, ...) read by a signal are **`Parameter`** nodes: a request depending on them is planned as a parametric request, so the class summary records `d spectrum / d field` availability (10.1). Typical classes: an LTI system (impulse response `h(t; params)`, method `H(w)`), a pulse / wavelet / window, a covariance kernel (method `psd`), a spectral PDE solver (`step(u)`), a filter bank. Each `$mtd` gets its own FST/summary keyed by `(impl, method, instantiation)`. A `ClassFstSummary` unions the requests of all methods. Virtual dispatch uses the concrete summary when devirtualized; otherwise the call site uses the conservative union and plans each override separately. Non-parametric fields are `Constant`.

## 4.6 Equations and implicit constructs

| Construct | FST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Convolution `conv(h, x)`, FIR/IIR filtering, overlap-add/save | **product in the dual domain**; direct versus FFT chosen by the cost model (9.2); block size by the overlap rules (`N ~ 4*M .. 8*M`) | F:P01.C01 (Convolution in Time), F:P06.C15 (FFT-based convolution, overlap-add/save) |
| Correlation / autocorrelation, Wiener-Khinchin | `conj(F)*G`, `abs(F)**2` | F:P01.C01, F:P06.C19 |
| Constant-coefficient ODE/PDE `P(d/dt) u = g`, `Laplacian u = f` | symbol substitution `d/dx -> i*k`, `Laplacian -> -abs(k)**2`; solve algebraically in the dual domain, invert (spectral solver); Green's-function kernels from F:P06.C20 | F:P02.C01 (Gradient/Divergence/Curl/Laplacian/Biharmonic/Fractional/Riesz symbols), F:P06.C20 |
| Deconvolution `y = h*x + n` | inverse filter `Y/H` is **ill-posed** where `H -> 0`: routed to the regularised route (Wiener / Tikhonov) in 7.11 | I:P06.C10 |
| Poisson summation, sampling `sum f(n*T)` | periodization identity of 7.9, with the aliasing condition | F:P01.C01, F:P06.C16 |
| Characteristic functions `E[e**(i*w*X)]` | **sign flip**: `phi_X(w) = F{f_X}(-w)`: a convention-D-like request; the registry encodes it as `b = +1` | F:P02.C04, F:P06.C11 |
| Fourier series `c_k`, partial sums, Parseval for series | `Periodic` route: comb spectrum with coefficients `2*pi*c_k` (7.8) | F:P06.C12 |
| Fractional / linear canonical transform | kernel family with the composition law `F_a F_b = F_(a+b)`, `LCT` matrices multiply; chirp-multiply-FFT-chirp realisation | F:P06.C17, I:P06.C08 |
| Tomography (Fourier slice), phase retrieval, super-resolution, NUFFT inversion | **inverse problems**: recognised, planned as regularised numerics, never closed-formed by guess (7.11) | I:P06.C09 - C13 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the FST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to a transform variable | the variable `V` | `Signal` | none (class `V`) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | linearity split | `Signal` | `Linearity`, `Linearity (extended)` |
| `a * b` | constant-factor extraction; **modulation** (`exp(i*w0*t)`, `cos/sin(w0*t)`), **window** product, `t**n` weighting, general product (multiplication theorem) | `Signal` | `Frequency Shifting`, `Cosine/Sine Modulation`, `Frequency Differentiation`, `Multiplication in Time` |
| `a / b` | rational signals (Lorentz / Cauchy forms), `sin(a*t)/t` (sinc), partial fractions | `Signal` | table rows, residue / PF rows |
| `a ** b` | powers `t**n` (delta derivatives), `abs(t)**(-a)` (homogeneous distribution), Gaussians via `exp` | `Signal` | table rows, `Homogeneity and tempered distributions` |
| `f(a*t + b)` | **affine argument**: scale + shift (+ reversal when `a < 0`) | `Signal` | `Time Scaling`, `Time Shifting`, `Time Reversal`, `Affine Coordinate Transform` |
| `conj(f)`, `re(f)`, `im(f)` | conjugation / symmetry rules | `Signal` | `Complex Conjugation`, symmetry tables |
| `diff(f, t, n)`, `f'` | differentiation theorem (`(i*w)**n`) | `Signal` | `Time Differentiation` |
| `integrate(f, t, -inf, t)` (running integral) | integration theorem with `pi*F(0)*delta(w)` | `Signal` | `Time Integration`, `Repeated integration` |
| `integrate(f(s)*g(t-s), s)`, `conv(f, g)` | convolution theorem | `Signal` | `Convolution in Time` |
| `delta(...)`, `H(...)`, `sign`, `comb`, `pv(1/t)` | distribution atoms | `Distribution` | `Dirac delta calculus`, `Boundary values and finite parts` |
| `abs`, `max`, `min`, `floor`, `frac`, ternary, `rect`, `tri`, `$match` | piecewise / window / sawtooth | `PiecewiseF` | section 4.4, window rows, `sawtooth` rows |
| `x[n]`, `a[i]`, `sum(...)` over an index, `x[(n - m) % N]` | discrete signal; circular shift; periodization `sum f(t - n*T)` | `Discrete` / `Periodic` | DFT / DTFT / series chapters |
| `fft(...)`, `ifft(...)`, `rfft`, `irfft`, `fft2`, `fftn`, `dct`, `dst`, `stft`, `czt`, `nufft` | **requests** (plan the algorithm, not the math) | request | 6.7, 7.8 |
| `fourier(...)`, `ifourier(...)`, `$eval("fourier ...")`, catalog `F{...}` / `F**(-1){...}` text | **a request** | request | 6.6, 6.7 |
| `A @ B`, `$einsum` over a frequency/time index, `$eigval`, `$diagconv` | circulant / Toeplitz structure: diagonalised by the DFT; `A @ x` with circulant `A` is `ifft(fft(c) * fft(x))` | `Signal` (matrix-valued) | F:P05.C05, F:P06.C14 |
| `(a, b, c)` tuple, vector field | componentwise / vector symbols | `Signal` | structural |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the FST adds no statement kinds, it only recognizes **where a request sits**, what it depends on, and which statement sequences are **spectral operators** (11.1). `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.12) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Custom activation / loss expressions given as strings | regex lexer path; P04 named leaves by registry name |
| Sampled data (arrays, buffers, tensors) | `Discrete` request: the data are the signal; algorithm planned from length and layout (7.8) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the FST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of both catalogs and both containers

*Computed* from [`fourier-transforms.md`](./fourier-transforms.md) (SHA-256 `a233d586...`, 1513 leaves = 1350 rows + 163 rules, 53 chapters, 6 parts) and [`inv-fourier-transforms.md`](../inv-fourier/inv-fourier-transforms.md) (SHA-256 `ffa46861...`, 1109 leaves = 995 rows + 114 rules, 23 chapters, 6 parts): **2622 leaves, 76 chapters**. Column `dist` counts leaves whose text carries a distribution marker (`delta(`, `delta'`, `delta^`, `III_`, `Dirac comb`, `P.V.`, `PV `, `tempered`, `distribution`), a **heuristic text count**; `route` is the chapter-level route legend below.

**Route legend** (how the FST reaches the leaves of a chapter):

| route | meaning | reached by |
| :-: | :--- | :--- |
| `PRP` | property / convention / theorem rules (rule leaves) | rewrite engine 7.3 (`Structural`), guards 7.7, convention registry 7.2 |
| `TBL` | pair rows (continuous 1-D / n-D, special-function, characteristic-function, rational-spectrum families) | forward PHF + regex fusion (`PhfExact`, `RegexFusion`); reverse PHF for the inverse side |
| `DST` | distribution-valued pairs and delta calculus | pair lookup + distribution typing 7.6 |
| `NAM` | Sentinel activation library (`named`) | `lookup_name`; tag-driven entry (below) |
| `DSC` | discrete: Fourier series, DTFT, DFT, FFT algorithms and counts, circulant, number-theoretic | discrete planner 7.8 (`Discrete` rung) |
| `WIN` | window functions with spectral constants | window tables 7.10 |
| `TFA` | time-frequency: STFT, Gabor, Wigner, ambiguity, wavelets, fractional, LCT, Zak | 7.10 |
| `SMP` | Poisson summation, sampling theory, compressed sensing | 7.9 |
| `GRP` | Fourier analysis on groups and Boolean functions | group planner (`GroupFt`) 7.8 |
| `SPD` | spectral estimation / power spectral density | windowed estimators 7.10 |
| `PDE` | symbol rules for ODE/PDE and vector operators | symbol substitution 4.6 |
| `APP` | optics, quantum, ML bridges (descriptive entries) | binding table 6.7 or explicit `@ft_rule`; never guessed |
| `MIR` | **inverted catalog pairs**: role-swapped copies of forward rows | reverse PHF of the forward tree (6.9); *not* stored twice in the matcher |
| `CTR` | contour / residue inversion rules | inverse ladder rung 13 (7.11) |
| `ILL` | ill-posed inverse problems (phase retrieval, deconvolution, tomography, super-resolution, NUFFT inversion) | regularised numerics, hand-off to the functional-approximation tree |
| `NUM` | numerical and probabilistic inversion methods | numeric ladder 7.14 |

| branch | chapter | leaves | rule | row | dist | route |
|:---|:---|---:|---:|---:|---:|:-:|
| F:P01.C01 | Core rules | 20 | 20 | 0 | 1 | `PRP` |
| F:P01.C02 | Fourier Transforms Table | 63 | 0 | 63 | 27 | `TBL` |
| F:P01.C03 | Higher-order patterns | 6 | 0 | 6 | 1 | `TBL` |
| F:P02.C01 | Advanced Fourier Rules | 24 | 24 | 0 | 0 | `PRP` |
| F:P02.C02 | Activation Functions | 16 | 0 | 16 | 10 | `DST` |
| F:P02.C03 | Softmax & Loss Functions (spectral domain) | 5 | 0 | 5 | 0 | `APP` |
| F:P02.C04 | Statistics and Probability | 14 | 0 | 14 | 0 | `TBL` |
| F:P02.C05 | Special Functions | 14 | 0 | 14 | 0 | `TBL` |
| F:P02.C06 | Vector and Matrix Calculus (k-space / spectral forms) | 8 | 0 | 8 | 0 | `PDE` |
| F:P03.C01 | Core Fourier Rules (explicit forms) | 9 | 9 | 0 | 0 | `PRP` |
| F:P03.C02 | Basic and Algebraic | 12 | 0 | 12 | 5 | `TBL` |
| F:P03.C03 | Exponentials and Logarithms | 6 | 0 | 6 | 2 | `TBL` |
| F:P03.C04 | Trigonometry | 6 | 0 | 6 | 2 | `TBL` |
| F:P03.C05 | Inverse Trigonometry | 1 | 0 | 1 | 0 | `TBL` |
| F:P03.C06 | Hyperbolic | 5 | 0 | 5 | 0 | `TBL` |
| F:P03.C07 | Inverse Hyperbolic | 1 | 0 | 1 | 1 | `TBL` |
| F:P03.C08 | Error Functions | 3 | 0 | 3 | 1 | `TBL` |
| F:P03.C09 | Gamma and Beta | 2 | 0 | 2 | 0 | `TBL` |
| F:P03.C10 | Lambert W, Polygamma and Integral Functions | 4 | 0 | 4 | 0 | `TBL` |
| F:P04.C01 | Activations: NonAdaptive ReLU / Sigmoid / Weighted-Sigmoid | 87 | 0 | 87 | 68 | `NAM` |
| F:P04.C02 | Activations: NonAdaptive MaxSig / Misc / SoftMax / SquareB | 63 | 0 | 63 | 49 | `NAM` |
| F:P04.C03 | Activations: Adaptive: complex, EIS, fractional, locally-a | 74 | 0 | 74 | 57 | `NAM` |
| F:P04.C04 | Activations: Adaptive ReLU / SAVE / Sigmoid / Softmax / Sq | 94 | 0 | 94 | 77 | `NAM` |
| F:P05.C01 | Polynomial Space | 7 | 0 | 7 | 1 | `TBL` |
| F:P05.C02 | Vector Space and Vector Calculus | 10 | 0 | 10 | 0 | `PDE` |
| F:P05.C03 | Function Spaces and Tempered Distributions | 6 | 0 | 6 | 2 | `DST` |
| F:P05.C04 | Tensors (nD FFT and spectral tensor fields) | 3 | 0 | 3 | 0 | `DSC` |
| F:P05.C05 | Matrices | 6 | 0 | 6 | 1 | `DSC` |
| F:P05.C06 | Number Theory and Discrete Structures | 6 | 0 | 6 | 0 | `DSC` |
| F:P05.C07 | Discrete, q-, Time-Scale and Stochastic Calculus | 9 | 0 | 9 | 1 | `DSC` |
| F:P06.C01 | Core Rules | 110 | 110 | 0 | 10 | `PRP` |
| F:P06.C02 | Corrected and extended one-dimensional pairs, algebraic an | 36 | 0 | 36 | 1 | `TBL` |
| F:P06.C03 | Gaussian family, chirps, Hermite and Mexican-hat pairs | 17 | 0 | 17 | 0 | `TBL` |
| F:P06.C04 | Time-limited, polynomial-window and pulse pairs | 19 | 0 | 19 | 2 | `TBL` |
| F:P06.C05 | Trigonometric, modulated and oscillatory pairs | 20 | 0 | 20 | 14 | `TBL` |
| F:P06.C06 | Window functions with spectral constants | 38 | 0 | 38 | 0 | `WIN` |
| F:P06.C07 | Bessel, Airy, Voigt and related special-function pairs | 12 | 0 | 12 | 0 | `TBL` |
| F:P06.C08 | Distributions, delta calculus and generalized functions | 45 | 0 | 45 | 26 | `DST` |
| F:P06.C09 | Multidimensional and radial Fourier transforms | 51 | 0 | 51 | 4 | `TBL` |
| F:P06.C10 | Sine, cosine and Hartley transforms, Mellin and Laplace re | 62 | 0 | 62 | 4 | `TBL` |
| F:P06.C11 | Characteristic functions phi_X | 75 | 0 | 75 | 5 | `TBL` |
| F:P06.C12 | Fourier series on the circle and torus | 78 | 0 | 78 | 3 | `DSC` |
| F:P06.C13 | Discrete-time Fourier transform | 37 | 0 | 37 | 7 | `DSC` |
| F:P06.C14 | Discrete Fourier transform | 40 | 0 | 40 | 6 | `DSC` |
| F:P06.C15 | Fast Fourier transform algorithms and exact operation coun | 37 | 0 | 37 | 0 | `DSC` |
| F:P06.C16 | Poisson summation, sampling theory and compressed sensing | 31 | 0 | 31 | 0 | `SMP` |
| F:P06.C17 | Time-frequency analysis | 37 | 0 | 37 | 7 | `TFA` |
| F:P06.C18 | Fourier analysis on groups and Boolean functions | 28 | 0 | 28 | 0 | `GRP` |
| F:P06.C19 | Spectral estimation | 21 | 0 | 21 | 0 | `SPD` |
| F:P06.C20 | Fourier methods for ODEs and PDEs with standard kernels | 34 | 0 | 34 | 0 | `PDE` |
| F:P06.C21 | Optics, imaging and scattering | 44 | 0 | 44 | 0 | `APP` |
| F:P06.C22 | Quantum mechanics and field theory in momentum space | 22 | 0 | 22 | 1 | `APP` |
| F:P06.C23 | Machine learning and signal-processing bridges | 35 | 0 | 35 | 0 | `APP` |
| I:P01.C01 | Core Inverse & Dirichlet Rules | 29 | 29 | 0 | 1 | `PRP` |
| I:P01.C02 | Inverse Fourier Transforms & Special Signals Table | 55 | 0 | 55 | 17 | `TBL` |
| I:P01.C03 | Higher-order patterns (inverse nth-order frequency rules) | 5 | 0 | 5 | 1 | `TBL` |
| I:P02.C01 | Advanced Inverse Fourier Rules | 15 | 15 | 0 | 2 | `PRP` |
| I:P02.C02 | Activation, Loss, Probability, Special, and Vector/Matrix  | 20 | 0 | 20 | 3 | `TBL` |
| I:P03.C01 | Inverted Catalog Pairs (from fourier-transforms.md) | 507 | 0 | 507 | 289 | `MIR` |
| I:P04.C01 | Activation Inverse Rules | 4 | 0 | 4 | 0 | `NAM` |
| I:P05.C01 | Inverse Spectral Transforms across Advanced Domains | 11 | 0 | 11 | 1 | `TBL` |
| I:P06.C01 | Core Rules | 48 | 48 | 0 | 1 | `PRP` |
| I:P06.C02 | Contour and residue inversion (rules) | 22 | 22 | 0 | 3 | `CTR` |
| I:P06.C03 | Rational and meromorphic spectra, F | 70 | 0 | 70 | 14 | `TBL` |
| I:P06.C04 | Branch-cut and fractional spectra | 19 | 0 | 19 | 0 | `TBL` |
| I:P06.C05 | Inverse transforms of products, shifts and spectral operat | 36 | 0 | 36 | 3 | `TBL` |
| I:P06.C06 | Inverse transforms of generalized functions | 34 | 0 | 34 | 14 | `DST` |
| I:P06.C07 | Inverse DTFT, DFT and FFT algorithms | 31 | 0 | 31 | 1 | `DSC` |
| I:P06.C08 | Inverse of time-frequency, wavelet and linear canonical tr | 29 | 0 | 29 | 2 | `TFA` |
| I:P06.C09 | Phase retrieval, minimum phase and spectral factorization | 29 | 0 | 29 | 0 | `ILL` |
| I:P06.C10 | Deconvolution and linear inverse filters | 28 | 0 | 28 | 0 | `ILL` |
| I:P06.C11 | Tomography, Radon inversion and filtered back-projection f | 25 | 0 | 25 | 0 | `ILL` |
| I:P06.C12 | Super-resolution, line spectra recovery and band-limited e | 20 | 0 | 20 | 1 | `ILL` |
| I:P06.C13 | Inverse NUFFT and recovery from irregular Fourier data | 11 | 0 | 11 | 0 | `ILL` |
| I:P06.C14 | Numerical inversion and probabilistic inversion | 27 | 0 | 27 | 2 | `NUM` |
| I:P06.C15 | Multidimensional and radial inversion formulas | 34 | 0 | 34 | 3 | `TBL` |
| **total** | 76 chapters (53 forward + 23 inverse) | **2622** | **277** | **2345** | **754** | |

**Route totals** (*computed*): forward subtree (1513): `TBL` 436, `NAM` 318, `DSC` 216, `PRP` 163, `APP` 106, `DST` 67, `PDE` 52, `WIN` 38, `TFA` 37, `SMP` 31, `GRP` 28, `SPD` 21. Inverse subtree (1109): `MIR` 507, `TBL` 250, `ILL` 113, `PRP` 92, `DST` 34, `DSC` 31, `TFA` 29, `NUM` 27, `CTR` 22, `NAM` 4. Both: `TBL` 686, `MIR` 507, `NAM` 322, `PRP` 255, `DSC` 247, `ILL` 113, `APP` 106, `DST` 101, `TFA` 66, `PDE` 52, `WIN` 38, `SMP` 31, `GRP` 28, `NUM` 27, `CTR` 22, `SPD` 21 (sum 2622). The `dist` marker counts 396 forward and 358 inverse leaves (754 of 2622, heuristic).

**Rule leaves** (277 = 163 forward + 114 inverse), sub-classified by text (*computed*, heuristic): **transform-operator rewrite rules** (the expression column contains `F{...}` or `F**(-1){...}`: shift, scale, modulation, differentiation, integration, convolution, ...) 38 forward + 21 inverse = 59, the rewrite system of 7.3; **convention / conversion rules** (`Convention A-E`, `Conversion A to B/C/D`, conversion tables for delta, Gaussian, differentiation, convolution, Parseval, duality, comb) 15 forward, the registry of 7.2; **theorem-like statements** (existence, inversion, Plancherel, Paley-Wiener, Bochner, Wiener, Hausdorff-Young, uncertainty principles, multiplier theorems, inequalities) 59 forward + 13 inverse = 72, which become **guards and space facts** (7.7), never rewrites; **other rules** (symmetry tables, moment theorems, algorithms, contour procedures, operator symbols) 51 forward + 80 inverse (of which the 22 `CTR` contour rules).

**The 318 forward activation leaves (`NAM`) carry a result tag** (*computed*): 163 `tempered distribution via F{f'} = i*w*F(w)` (the **derivative route**: transform `f'`, an `L1` function, and integrate: `F{f} = F{f'}/(i*w) + pi*F{f'}(0)*delta(w) + 2*pi*f(-inf)*delta(w)`; see Example C), 39 `piecewise tempered distribution (-1/w**2, delta, delta' terms)`, 39 `Gaussian / Lorentzian / resolvent spectrum via numerical quadrature`, 24 named tempered forms with `csch` / Dirac terms, 17 `multidimensional k-space / FFT along the feature dimension`, 12 `weighted sum of shifted Dirac impulses`, 7 `spherical Bessel / Hermite-Gaussian`, 6 `fractional-order symbol (i*w)**alpha`, 3 `2D complex-plane / Wirtinger`, 8 literal closed forms. The tag selects the ladder entry point (derivative route, quadrature, FFT along an axis) and is **advisory**: the verified result decides.

**Inverted-pair mirror** (*computed*): of the 507 leaves of `I:P03.C01`, **447 are verbatim role-swapped copies of forward rows** (302 from the four activation chapters, 46 from `F:P01.C02`, the rest from `F:P01.C03`, `F:P02.C02-C06`, `F:P03.*`, `F:P05.*`). The remaining 60 do not match a forward row verbatim; every one inspected shows **truncation at an unescaped `|`** (the forward text contains absolute-value bars, so `-pi * |w|` is stored as `-pi * `). The FST treats these as **catalog defects repaired from the forward row** (the mirror is regenerated, never matched from the damaged text) and lists them in the generation record (19); it never builds a pattern from a truncated cell.

**Duplicate keys** (*computed*, key = FNV-1a of the whitespace-free expression, the container definition): forward 1477 distinct keys over 1513 leaves (33 keys shared by 2 or more leaves, 36 extra leaves), inverse 1021 distinct over 1109 (61 shared keys, 88 extra). Duplicates are the container's *duplicate-key case*; the FST resolves them by branch scope and by the leaf's convention label, and requires equal results when both leaves fire (a divergence is a catalog defect reported at build time, not a runtime choice).

---

# 6. THE MATCHING ENGINE (FOURIER TREES + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete`-without-length | `O(1)` | no match needed (constant: factored by linearity; discrete: DFT planner 7.8) |
| 2 | **Forward PHF** on canonical key32 (container section 7), then canonical-hash verification (constants `a, T, w0, t0, n` bound as *parameters* of the leaf, not compared by value); **for an inverse request or a dual lookup, the reverse PHF** on the key of the spectral-side text (6.9) | `O(1)`, <= 2 probes | `PhfExact` / `PhfReverse` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (affine argument, equality marker, unit-modulus factor, window class) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference -> `lookup_name` (activation registry, 322 `named` leaves) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, constant multiple, product, composition with affine argument, derivative, convolution, periodization, comb) | `O(1)` | `Structural` |
| 6 | `@ft_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (rational -> partial fractions / residue; sibling-shaped -> Laplace/Mellin/Hankel/Z; series-friendly -> series; Fourier-type integral -> IST) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.14) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16061` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`catalog-function(a*t + b)`, `exp(i*w0*t) * g`, `cos(w0*t) * g`, `g * g`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and *non-regular* conditions specific to transforms (the affine argument has a *constant* `a != 0`; a modulation frequency is constant; two window widths are equal; a convention label is consistent; a sampling interval satisfies the aliasing inequality) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the FST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "ft:" kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "V"        # a transform variable (t, x, or the sequence index n)
             | "C"        # constant w.r.t. the variable set (any)   | "C0" "C1" "C2" "Cm1" "Ci"   # value-specialized constants; Ci = imaginary multiple
             | "L"        # affine in V: a*V + b with a a nonzero constant (scale + shift trigger)
             | "Q"        # quadratic polynomial in V (Gaussian / chirp exponent)
             | "R"        # rational function of V
             | "E"        # exp of an affine real expression: exp(L) (damped / growing exponential)
             | "Em"       # unit-modulus phase factor exp(i*C*V): frequency-shift trigger
             | "Gq"       # exp of a quadratic: Gaussian (real part) or chirp (imaginary)
             | "T"        # sin or cos of an affine argument (cosine/sine modulation trigger)
             | "H"        # one-sided / sign factor: H(V), H(-V), sign(V), indicator of a half-line
             | "W"        # compact-support window factor: rect, tri, interval indicator, piecewise polynomial of bounded support
             | "D"        # Dirac family: delta, delta^(n), comb III_T
             | "P"        # principal-value / homogeneous kernel: P.V. 1/V, abs(V)**(-a), 1/V**2 (finite part)
             | "Z"        # periodic function of known period
             | "S"        # sum of catalog-class terms (linearity candidate)
             | "I"        # discrete index sequence x[n] or array
             | "Y"        # spectral-side expression (inverse requests, duality)
             | "G"        # general unclassified signal sub-expression
             | "U"        # unclassified
             | "M"        # matrix / tensor valued
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fsinc, Faff, Fmod)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (forward leaf n, or inverse leaf n with prefix "Ki")
```

The class lattice used by verify is `V < L < Q`, with `E`, `Em`, `Gq`, `T`, `H`, `W`, `D`, `P`, `Z` as separate branches, `S` above sums, and `G` above all (a `G` node can later be proved `L`/`Q`/`E` and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `exp(-a*t**2)` | `pow/2 V C2` -> `Q`; `mul/2 Cm1 ...`; `call:exp/1 Q` -> **`Kgauss`** (row `e**(-a*t**2)`) |
| `exp(-(2*t - 3)**2) * cos(5*t)` | `mul/2 C2 V` -> `L`; `sub/2 L C3` -> `L`; `pow/2 L C2` -> `Q`; `call:exp/1 Q` -> `Gq`; `call:cos/1 L` -> `T`; `mul/2 Gq T` -> **modulation fusion** (`Fmod`), then the affine rule on the Gaussian |
| `sin(t)/t` | `call:sin/1 V` -> `T`; `div/2 T V` -> **`Ksinc`** (row `sin(a*t)/t -> pi*rect(w/(2*a))`, `a = 1`) |
| `sin(t)/t * sin(t)/t` | `call:sin/1 V`; `div/2 T V` -> `Fsinc`; `mul/2 Fsinc =` -> **`K((sin(a*t)/t)**2)`** (equality marker) |
| `exp(-a*t) * H(t)` | `call:exp/1 L` -> `E`; `call:H/1 V` -> `H`; `mul/2 E H` -> **`Kcausal`** (row `e**(-a*t)*H(t) -> 1/(a + i*w)`) |
| `1/(t**2 + a**2)` | `pow/2 V C2` -> `Q`; `add/2 Q C` -> `Q`; `div/2 C1 Q` -> `R`; **`Klorentz`** (row `1/(t**2 + a**2) -> (pi/a)*e**(-a*abs(w))`) |
| `sum_n delta(t - n*T)` | `sub/2 V ...` -> `L`; `call:delta/1 L` -> `D`; `sum/2 D idx` -> **`Kcomb`** (row `III_T`) |
| `x[n] = a**n` (length `N`) | `pow/2 C I`-type line with index -> `I`; **`Kdft_geom`** (DFT row `a**n -> (1 - a**N)/(1 - a*W**k)`) |

## 6.4 Compiling the rule automaton (`FstRuleAutomaton`)

At build time the forward and inverse trees (and the built-in fusion table) are compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[VLQ]`); `U` accepts any signal class.
- **Pattern generation from catalog text**: catalog expressions use `t` (or `x`) for the variable, `a, b, T, w0, t0, n, m` for constants and `x[n]` / `sum_(n=...)` for index variables; the generator tokenizes the expression, maps constants to `C`, `t` to `V`, `a*t + b` to `L`, `t**2` to `Q`, `f(t)`/`g(t)` to `G`/`U`, and moves each parenthesized side condition (`(a > 0)`, `(Re(a) > 0)`, `(0 < a < 1)`, `(n >= 0 integer)`) into a **`DomainGuard`** attached to the leaf; the guard is not part of the regex. A cell that ends in a dangling operator (the pipe-truncation defect of 5.4) is **rejected by the generator** (a build-time format error carrying the container errors `E8144` / `E8148` / `E8160`), never compiled.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `t**n` with `C` exponent loses to `t` (`C1`), which loses to `t**n * e**(-a*t) * H(t)`.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **affine test** (`a` constant nonzero), **unit-modulus test** (the exponent of an `Em` factor is purely imaginary and linear in `V`), window-width equality, and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 2345 pair rows (flat-matchable) against `RegexLimits.max_set_patterns = 4096` -> `ceil(2345 / 4096) = 1` shard, partitioned (if the limit is lowered) by head family; the 277 rule leaves are structural combinators (not flat patterns); the hot set holds only the fusion-trigger transitions (target: tens to low hundreds of patterns). Every `named` leaf (322) has only a name pattern in the `name-*` shard.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the **pair** of tree SHA-256 values (forward `3074a2bf...` container, inverse `c54542c8...` container; catalog SHA in section 19).

### Built-in fusion families (each target is a catalog leaf, a rule, or a property chain)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / chain (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, U)` | `Linearity` | `C` free of `V` |
| Affine argument | `call:F(L)`, `pow(L, Cn)`, `exp(neg(L))` | table leaf `F` + `Time Scaling` + `Time Shifting` (+ `Time Reversal` if `a < 0`): `F{f(a*t+b)} = e**(i*b*w/a) F(w/a)/abs(a)` | `a` nonzero constant |
| Frequency shift | `mul(Em, G)` | `Frequency Shifting`: `F(w - w0)` | exponent imaginary-linear |
| Cosine / sine modulation | `mul(call:cos(L), G)`, `mul(call:sin(L), G)` | `Cosine Modulation`, `Sine Modulation` | `a` constant, `w0` real |
| `t**n` weighting | `mul(pow(V, Cn), G)`, `mul(V, G)` | `Frequency Differentiation`: `i**n F^(n)(w)` | `t**n g` in `L1` or distributional |
| Derivative | `call:diff/2 G C` | `Time Differentiation`: `(i*w)**n F(w)` | `g` regular enough (7.7) |
| Running integral | `call:integral(-inf..t)/1 G` | `Time Integration`: `F/(i*w) + pi*F(0)*delta(w)` | `F(0)` exists (limits hand-off) |
| Convolution | `call:conv/2 G G` | `Convolution in Time`: product | space condition (7.7) |
| Product of two catalog functions | `mul(K, K)` | `Multiplication in Time`: `(1/(2*pi)) F * G`; closed rows for Gaussian*Gaussian, rect*rect (= tri), Lorentz*Lorentz | frequency-side convolution defined |
| Square (equality) | `mul(U, =)` | squared-window leaf (`(sin(a*t)/t)**2 -> pi*a*tri(w/(2*a))`, `sech**2`, `rect*rect`) instead of a generic product | hash-cons equality |
| Causal exponential | `mul(E, H)`, `mul(pow(V,Cn), E, H)` | `e**(-a*t)*H(t)` family (`1/(a + i*w)**(n+1)`, damped sine/cosine) | `Re a > 0` |
| Gaussian / chirp | `call:exp(Q)` | Gaussian rows, chirp rows (`e**(i*a*t**2)`), Hermite-Gaussian | real/imag part of the quadratic coefficient, branch of `sqrt` |
| Rational (Lorentz, Cauchy) | `div(C, Q)`, `div(R, R)` | `1/(t**2 + a**2)` rows, `1/(a +- i*t)**n` rows; PF + residue otherwise | pole locations |
| Window product | `mul(W, G)` | window rows and time-limited pair rows; **band-limited / time-limited duality** | support hull |
| Dirac family | `call:delta(L)`, `sum(call:delta(L), idx)` | `Dirac delta calculus`, comb row | scaling `delta(c*t)` |
| Periodization | `sum(call:F(sub(V, mul(Cn, CT))), idx)` | `Poisson Summation`: comb of `F(2*pi*k/T)/T` | decay of `F` (7.9) |
| Sum of catalog terms | `add(K, K)`, `add(S, K)` | `Linearity` | each term transformable; **no split of a sum whose parts have no common space** |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The FST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.{}]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= fourier|ifourier|F|F\*\*\(-1\)|fft|ifft|rfft|irfft|dft|idft|stft|P\.V\.|inf
```

The catalog's operator spellings `F{f(t)}(w)`, `F**(-1){F(w)}(t)` are parsed as request nodes (`{...}` groups the argument, the trailing `(w)` names the output variable). `inf` is a keyword only inside bounds; `PV`/`P.V.` is a kernel head. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16066`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`FstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to tree leaves, for leaves that cannot be recognized from shape alone (`APP` entries):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `fourier`, `ifourier`, `fft`, `ifft`, `rfft`, `irfft`, `hfft`, `fft2`, `ifft2`, `fftn`, `ifftn`, `dct`, `idct`, `dst`, `idst`, `hartley`, `stft`, `istft`, `frft`, `lct`, `czt`, `nufft`, `periodogram`, `welch`, `spectrogram`, `fftconvolve`, `$eval("fourier ...")`, `$ft` (**PENDING CONVENTION**) |
| Window constructors | `rect`, `tri`, `hann`, `hamming`, `blackman`, `blackmanharris`, `nuttall`, `flattop`, `bartlett`, `welch`, `kaiser`, `gaussian`, `tukey`, `dpss` (rows of F:P06.C06) |
| Distribution atoms | `delta`, `H`, `sign`, `comb`, `pv`, `fp`, `abs(t)**a` (homogeneous) |
| Signals library | `$std::signals` filters, spectral estimation (PSD), deconvolution, tomography/NUFFT utilities (APP/ILL chapters) |
| Advanced math | `$std::advmath` calculus/limits, series-approx, diffeq, geometry-fields libraries (spectral PDE solvers) |
| Special functions / statistics | `$std::math`, `$std::numerics` special-function and distribution calls; characteristic-function rows F:P06.C11 |
| Layers / activations | Sentinel activation registry (`Activation("<name>")`) via `NamedClass` (F:P04, I:P04: 322 leaves) |
| Linear algebra | `$std::linalg`: circulant, Toeplitz, DFT matrices, convolution operators (F:P05.C05, F:P06.C14) |

A signal intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `fourier-regex.csv`, `fourier-regex-sets.csv`, `fourier-id-map.md` (and the `inv-` counterparts). **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** Neither catalog has an id column, so the FST allocates ids by the word layout `word32 = bank << 16 | pid` with **`bank = 0x0010` forward, `0x0011` inverse** (**PENDING CONVENTION**; the integral engine uses bank `0x0000`) and `pid = block << 8 | slot`, where `block` = global chapter index in catalog order and `slot` = position of the leaf in its chapter, appended **never reused**. Forward: the 53 chapters take blocks `0x00..0x34` (largest chapter F:P06.C01, 110 leaves, fits one block). Inverse: the 23 chapters take blocks `0x00..0x16`, **except that I:P03.C01 has 507 leaves (> 256 slots) and takes two consecutive blocks** (the *wide-chapter rule*: `ceil(n/256)` blocks), so the later inverse chapters are shifted by one block (total 24 blocks `0x00..0x17`). Plenty of blocks remain free (forward 203, inverse 232) for growth. A regex hit carries the permanent id, resolved to the leaf through the tree's `pid_to_leaf[]` table, then to the 8-byte hot leaf; ordinals change on rebuild, ids do not.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7), `named` leaves |

## 6.9 Forward and reverse keys: how the inverse subtree is matched `[TEC]`

The forward tree keys each pair by the FNV-1a of its **time-side** text. The inverse tree's native chapters (`I:P01.C02`, `I:P06.C03-C05`, ...) key the **spectrum-side** text. The FST keeps **one PHF per tree** and adds a **reverse index** over the forward tree: for every forward pair row the key32 of the canonical **result** text, with the entry `(forward leaf, role = Inverse)`. *Computed*: 1350 forward rows give 1294 distinct reverse keys (50 keys with more than one row, resolved by shape and guard). Consequences:

- an inverse lookup `ifourier(Y, w, t)` first probes the **native inverse PHF** (rational/branch-cut/contour chapters), then the **reverse index**; a hit in the reverse index is exactly an `I:P03.C01` mirror row without a second copy in the matcher (that chapter is `MIR`, 5.4);
- a **duality** lookup (7.3) is the same reverse probe on the *signal* expression read as a spectrum (`F{F(t)}(w) = 2*pi*f(-w)`);
- the convention label of the hit decides the **conversion** applied before the result is returned (7.2): the key is convention-independent because constants are parameters and the variable is canonical (`t`, `w`); a pair stored in convention B (`xi`) is keyed after the registry substitutes `xi -> w/(2*pi)`.

The same two-key scheme is what the sibling engines use for their forward/inverse catalogs (3.2): `TecPairIndex { fwd_phf, rev_index }`.

---

# 7. THE TECHNIQUE LADDER AND THE TRANSFORM-ENGINE CORE

## 7.1 Order, rung contract and early exit

A request that is not satisfied directly by an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified closed form, distribution or transform program), **Reduced** (a new, strictly simpler sub-request; the rung's identity is recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable". Rung number = `FstTechnique` value + 1.

| # | Rung (`FstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 1 | `Table` — forward PHF / reverse PHF / regex flat match (7.4) | signal (or spectrum) head matches a leaf | no |
| 2 | `Linearity` — sums and constant factors (7.3) | `add`/`sub`/`mul(C, U)` at the root | no |
| 3 | `AffineArg` — scale, shift, reversal, conjugation (7.3) | `F(a*t + b)` with a catalog `F` | no |
| 4 | `Modulation` — frequency shift, cosine/sine modulation (7.3) | `Em`, `T` factor times `G` | no |
| 5 | `Derivative` — `t**n` weighting, `diff`, running integral (7.3) | those wrappers | yes |
| 6 | `ProductConv` — products, convolutions, squares (7.5) | two non-constant factors, `conv` | yes |
| 7 | `Duality` — one reverse probe (7.3) | spectrum-side catalog shape in the signal slot | no (budget 1) |
| 8 | `Symmetry` — even/odd/real reductions to one-sided kernels (7.13) | `Even`/`Odd`/`Real` flags | yes |
| 9 | `Periodic` — Fourier series, comb spectrum, Poisson (7.8, 7.9) | `Periodic` / periodization | yes |
| 10 | `Special` — completing the square (Gaussian, chirp), Cauchy and Hermite families | class `Gq`, `R` | yes |
| 11 | `Discrete` — DFT/FFT planner (7.8) | `Discrete` signal, kinds `Dft/Dtft/DftND/Czt/GroupFt` | no (entry rung for those kinds) |
| 12 | `Window` — window / leakage tables, STFT family (7.10) | window class `W`, `Stft`, `Windowed` | yes |
| 13 | `Distribution` — Abel/Gauss regularisation, derivative route (7.6) | non-`L1` signals, activation tags | yes |
| 14 | `Contour` — closing-contour inversion via the residue engine (7.11) | inverse of meromorphic spectra | yes |
| 15 | `PartialFractions` — rational spectra (7.11) | inverse of class `R` spectra, rational signals | no |
| 16 | `Sibling` — Laplace / Mellin / Hankel / Z hand-off (10.8) | causal exponentials-order signals, power laws, radial, sequences | yes |
| 17 | `Integral` — defining integral through the IST (10.2) | table miss, Fourier-type integral | yes |
| 18 | `Numeric` — FFT / oscillatory quadrature ladder (7.14) | all above `Pass`, or cost model says cheaper | no (always last in the symbolic wish) |

**Direction-specific entry.** *Forward continuous*: rungs 1-7, then 10, 13, 16-18. *Forward discrete* (`Dft`, `Dtft`, `Czt`, `GroupFt`): rung 11 first, then 9/12 as qualifiers. *Inverse*: rung 1 over the native inverse PHF **and** the reverse index, then 2-4 (mirrored property rules of I:P01.C01 / I:P06.C05), 15 or 14 for rational/meromorphic spectra, 13 for distribution spectra, 16-18. *Ill-posed inverse* (class `ILL`): rung 18 only, with regularisation (7.11).

**Reduction measure.** Every `Reduced` step must lower a well-founded measure `mu(request) = (wrapper_depth, node_count, dual_budget_left)` in lexicographic order. A rung that cannot show a decrease returns `Pass`. This is the *global termination guard*; with it the ladder runs at most `ladder_budget` rung applications (target default 256 per request) before `E16067`. `Duality` is the only rung that can raise `node_count`; it is guarded by `dual_budget_left` (start value 1) and by the requirement that its result be a table hit (7.3), which is what keeps `mu` decreasing.

---

## 7.2 `[TEC]` Convention registry and automatic conversion

**Definition (catalog convention E, Mathematica `FourierParameters {a, b}`).** To avoid a clash with the constants `a, b` of signals the text writes the pair as (`ca`, `cb`):

```
forward :  T(w)   = ka * integral f(t) * e**(i*cb*w*t) dt          ka = sqrt(abs(cb) / (2*pi)**(1 - ca))
inverse :  f(t)   = ki * integral T(w) * e**(-i*cb*w*t) dw         ki = sqrt(abs(cb) / (2*pi)**(1 + ca))        (ka * ki = abs(cb) / (2*pi))
```

| label | name (catalog) | `(ca, cb)` | forward scale | inverse scale | `1` transforms to | Parseval `integral abs(F)**2` | convolution `F{f*g}` | derivative `F{f'}` |
| :-: | :--- | :--- | :-: | :-: | :--- | :--- | :--- | :--- |
| A | angular, non-unitary (**catalog default**) | `(1, -1)` | `1` | `1/(2*pi)` | `2*pi*delta(w)` | `2*pi * integral abs(f)**2` | `F*G` | `i*w*F` |
| B | ordinary frequency `xi`, unitary | `(0, -2*pi)` | `1` | `1` | `delta(xi)` | `integral abs(f)**2` | `F*G` | `2*pi*i*xi*F` |
| C | angular, unitary | `(0, -1)` | `1/sqrt(2*pi)` | `1/sqrt(2*pi)` | `sqrt(2*pi)*delta(w)` | `integral abs(f)**2` | `sqrt(2*pi)*F*G` | `i*w*F` |
| D | physics, plus sign | `(1, 1)` | `1` | `1/(2*pi)` | `2*pi*delta(w)` | `2*pi * integral abs(f)**2` | `F*G` | `-i*w*F` |
| E | general | any `(ca, cb)` | `ka` | `ki` | `(2*pi)**((1+ca)/2)/sqrt(abs(cb)) * delta(w)` | `(2*pi)**ca * integral abs(f)**2` | `F*G / ka` | `-i*cb*w*F` |

The table rows reproduce the catalog's own conversion tables (F:P06.C01 ordinals 584-598) from the single closed formulas above; the registry **derives** every constant instead of storing five copies. General constants (derived once, checked against the catalog for A-D): convolution `F{f*g} = F*G/ka`; product `F{f*g} = ki * (F conv G)`; duality `F{F}(w) = (2*pi)**ca * f(-w)`; Plancherel `integral abs(F)**2 dw = (2*pi)**ca * integral abs(f)**2 dt`; shift `F{f(t - t0)} = e**(i*cb*w*t0) F`; affine `F{f(alpha*t + beta)}(w) = e**(-i*cb*w*beta/alpha) * F(w/alpha) / abs(alpha)`; moment `F{t*f} = F'(w)/(i*cb)`.

**Conversion between conventions.** A pair stored in `(ca, cb)` is rewritten into `(ca', cb')` by

```
c = cb' / cb ;   m = ka' / ka ;    T'(w') = m * T(c * w')            (substitute the frequency variable, scale the value)
```

Checks (A -> B: `c = 2*pi`, `m = 1`; A -> C: `c = 1`, `m = 1/sqrt(2*pi)`; A -> D: `c = -1`, `m = 1`) reproduce the catalog's `Conversion A to B / C / D`. The substitution `w -> c*w'` is executed **symbolically on the result expression** with the **atom scaling rules** below (the part generic substitution gets wrong):

| Atom `u(w)` | `u(c*w')` | Atom | `u(c*w')` |
| :--- | :--- | :--- | :--- |
| `delta(w)` | `delta(w')/abs(c)` | `delta^(n)(w)` | `delta^(n)(w')/(c**n * abs(c))` |
| `P.V. 1/w` | `(1/c) * P.V. 1/w'` | `sign(w)` | `sign(c) * sign(w')` |
| `H(w)` | `H(w')` if `c > 0`, `H(-w')` if `c < 0` | `abs(w)**s` | `abs(c)**s * abs(w')**s` |
| `rect(w/W)` | `rect(w'/(W/abs(c)))` | `III_T(w)` | `(1/abs(c)) * III_(T/abs(c))(w')` |
| finite part `f.p. 1/w**2` | `(1/c**2) * f.p. 1/w'**2` | analytic factor `e**(i*w*t0)` | `e**(i*c*w'*t0)` |

This table is for **Cartesian** atoms on a line. **Radial** atoms of the Hankel engine scale differently (`delta(k - a)/k` under `k -> c*k'` carries `c**(-2)`, not `c**(-1)`: the weight is `k dk`); a sibling with its own atoms supplies its own table (hankel 7.2) and the conversion machinery of this section is reused unchanged.

*Checked numerically in pure Python*: the Gaussian pair converted A -> B reads `F_B{e**(-t**2/2)}(xi) = sqrt(2*pi) * e**(-2*pi**2*xi**2)` and at `xi = 0.3` the defining integral gives 0.424183023 (formula 0.424183023); A -> C for `e**(-1.5*abs(t))` at `w = 2`: `0.48/sqrt(2*pi) = 0.191492295` (quadrature 0.191492295); the delta rule A -> B: `F_B{1} = delta(xi)`, verified by test-function pairing with `e**(-pi*xi**2)`: `integral e**(-pi*t**2) dt = 1 = <delta, phi>`. A conversion that loses a delta weight would fail the pairing stamp (8.4).

**Request convention, default and inference.** The convention of a request is, in priority order: an explicit field (`FstConfig.convention`, per-call argument; spelling **PENDING CONVENTION**), a convention annotation in `$eval` text (`F_B{...}`, `F**(-1)_C{...}`), the callee's documented convention (`$std::signals` `fft` family: `Backward` DFT scaling, frequency in cycles/sample), else **A**. Probability requests (`characteristic function`, `E[e**(i*w*X)]`) use `cb = +1` (convention D with `ca = 1`): `phi_X(w) = F_D{f_X}(w) = F_A{f_X}(-w)` (F:P06.C11). A convention is **never inferred from numeric values**. Operands of one theorem must share a convention; mixed operands are converted to the request's convention first (`E16064` if a conversion rule is missing, e.g. an unlabelled row or an atom outside the table).

**Discrete conventions.** `TecDftNorm`: forward scale `s = 1` (`Backward`, `IDFT` has `1/N`), `1/sqrt(N)` (`Ortho`), `1/N` (`Forward`). The DFT sign is `-` (`W = e**(-2*pi*i/N)`) with the swapped-kernel variant carried as `cb = +1`. Relations used by the planner: `DFT = samples of the DTFT at w_k = 2*pi*k/N` and `dt * dw = 2*pi/N` for the discretised continuous transform (7.9).

**Contour direction depends on the convention.** The inverse integrand is `e**(-i*cb*w*t)` and `abs(e**(-i*cb*(u + i*v)*t)) = e**(cb*v*t)`: it decays in the **upper** half plane iff `cb*t < 0`. For A, B, C: `t > 0` closes upward; for D: `t > 0` closes **downward**. Causality moves with it: in A a causal `f` has `F` analytic in the lower half plane (poles of `1/(a + i*w)` at `w = i*a`), in D the poles flip to the lower half plane. The residue hand-off (7.11) takes this from the registry, never from the catalog text of one row.

---

## 7.3 `[TEC]` The property application engine: a rewrite system with termination

**Wrappers.** A signal expression is parsed (Stage A/B) into a *property chain* around a core. Wrapper kinds and the catalog rules that implement them (forward leaf ordinals of F:P01.C01 unless noted; inverse mirrors are I:P01.C01 ordinals 0-16):

| Wrapper `P[g]` | Rewrite `T[P[g]] -> Phi_P(T[g])` (convention A shown) | Forward leaf | Inverse leaf | Space condition (7.7) |
| :--- | :--- | :-: | :-: | :--- |
| sum / constant | `a*G + b*H` | 0, 628 | 0 | common space of the terms |
| shift `g(t - t0)` | `e**(-i*w*t0) G(w)` | 1, 631 | 2 | any |
| modulation `e**(i*w0*t) g` | `G(w - w0)` | 2, 630 | 1 | any |
| scale `g(alpha*t)` | `G(w/alpha)/abs(alpha)` | 3, 629 | 3 | any, `alpha != 0` |
| reversal `g(-t)` | `G(-w)` | 4, 632 | 4 | any |
| conjugation `conj(g)` | `conj(G(-w))` | 5, 633 | 5 | any |
| affine `g(alpha*t + beta)` | composed shift/scale/reversal (7.2 formula) | 91 (n-D) | — | any |
| cosine / sine modulation | `(G(w-w0) +- G(w+w0))/2` (`/(2i)` for sine) | 18, 19 | derived | any |
| derivative `g^(n)` | `(i*w)**n G(w)` | 7, 8, 634, 635 | 10, 11 | classical: `g in C^n`, `g^(k) in L1`; distributional: always |
| weight `t**n g` | `i**n G^(n)(w)` | 9, 10, 636 | 12, 13 | `t**n g in L1` or distributional |
| running integral | `G/(i*w) + pi*G(0)*delta(w)` | 11, 637, 638 | 14 | `G(0)` exists (limits hand-off); classical when `G(0) = 0` and `g in L1` |
| convolution `g * h` | `G H` | 12, 639, 640, 644 | 15, 16 | `L1*L1`, `L1*L2`, `S'*S`, `E'*S'`, half-line causal pairs |
| product `g h` | `(1/(2*pi)) (G * H)` | 13, 641 | 16 | `L2 * L2`; frequency-side convolution defined (7.5) |
| cross/auto-correlation | `conj(G) H`, `abs(G)**2` | 15, 16, 642, 643 | — | as convolution |
| periodization `sum_n g(t - n*T)` | `(2*pi/T) sum_k G(2*pi*k/T) delta(w - 2*pi*k/T)` | 17 (Poisson), 1261 | — | `G` decays; 7.9 |
| duality | `T{G}(w) = 2*pi * g(-w)` | 6, 646 | 9 | reverse-probe hit (below) |

Symmetry rules (F:P06.C01 ordinals 647-657; I:P01.C01 6-8) are **flag propagators**, not rewrites: real `f` => `F(-w) = conj(F(w))`; real-even => real-even; real-odd => imaginary-odd; Hermitian `f` => real `F`. They feed `FstFlag` (`Real`, `Even`, `Odd`, `Hermitian`) and the symmetry stamp.

**Algorithm (deterministic normal form).**

```
transform(node, conv):                                        # returns TecResult
    n <- canonicalize(node)                                   # merges nested affine wrappers: g(a1*(a2*t+b2)+b1) -> g((a1*a2)*t + (a1*b2+b1))
    if table_hit(n):  return instantiate(hit, conv)           # rung 1, with convention conversion (7.2)
    for W in NORMAL_ORDER:                                    # sum, constant, conj, affine, modulation, derivative/weight, integral, conv/product
        if outermost_wrapper(n) is W:
            children <- transform(child_i, conv) for each operand of W     # strictly smaller measure
            return compose(Phi_W, children)                   # includes space, type, region, flags (7.6, 7.7)
    if duality_budget > 0 and reverse_probe_hit(n):           # n is a spectrum-side catalog expression: rung 7
            return dualize(reverse_probe_hit(n)); duality_budget <- duality_budget - 1
    return Pass
```

**Termination and determinism.** Let `d(n)` be the number of wrapper nodes on the longest root-to-leaf path of the expression and `|n|` its node count. Every non-duality rule replaces a node by calls on its operands, each strictly smaller in `(d, |n|)` lexicographic order (an affine wrapper loses one level, a product splits into two strictly smaller operands). The loop is therefore finite with at most `|n|` rule applications. **Duality** is applied at most once on any root-to-leaf path (`duality_budget`), and only when the reverse probe returns a *table hit*, so the dual sub-request is closed immediately (a `Table` result, `d = 0`); the potential `Pi = 2*d + duality_budget` strictly decreases at every step including the dual one, which excludes the `F, F, F, ...` ping-pong (`F{F{f}} = 2*pi*f(-t)` would otherwise cycle). **Confluence**: the wrappers are the generators of the affine group acting on `(t, w)` and of the abelian group of modulations; applying any two applicable outermost wrappers in either order gives the same expression after canonicalisation. The engine nevertheless fixes `NORMAL_ORDER` (sum, constant, conjugation, affine, modulation, derivative/weight, integral, convolution/product), so the derivation and the **trail are unique** and independent of lane count.

*Worked chain* (Example B, section 17): `exp(-(2*t - 3)**2) * cos(5*t)` is `cos-modulation( affine( Gaussian ) )`: the outermost wrapper is the cosine modulation (rule 18), its operand is a `Gq` core with affine argument `alpha = 2`, `beta = -3`, so rule 3/1 compose into `e**(-3*i*w/2) * G(w/2)/2` with `G = sqrt(pi) e**(-w**2/4)` from the table row `e**(-a*t**2)`, `a = 1`. Three rule applications, one table hit.

---

## 7.4 `[TEC]` Pair lookup by regex flat line

Forward: the canonical signal text (constants parameterised) is hashed (FNV-1a, 32 bit) and probed in the forward PHF; the leaf's `DomainGuard` and convention label are then checked; the leaf's result program is instantiated with the bound constants and **converted** (7.2). Inverse: the canonical spectrum text is probed in the native inverse PHF, then in the reverse index of the forward tree (6.9). When the key probe fails but the head belongs to the fusion-trigger set, the flat line of the node is run through the `flat-*`/`chain-*` shards (6.4). Rules for the lookup:

- A leaf whose guard fails is **not** a hit: `e**(-a*t)*H(t)` with `Re a = 0` re-routes to the regularisation rung (7.6), `abs(t)**(-a)` with `a >= 1` re-routes to the finite-part rows (F:P06.C08), `t**n` with non-integer `n` to the homogeneous-distribution rows.
- **Constants are parameters**: `a`, `T`, `t0`, `w0`, `n` are bound by the matcher; a leaf with a *literal* (`e**(-t**2/2)`, `sech`, `Ai(t)`) matches that literal only.
- **Duplicates** (5.4) resolve by branch scope and convention label; when two duplicates both fire and differ, the build reports a catalog defect.
- **Cost**: `O(1)` per probe, at most two probes (CHD), the shard run only on fusion-trigger nodes.

---

## 7.5 `[TEC]` Composite recognition: products, convolutions, shifted/scaled/modulated forms, sums

```
recognise(S):                                                  # S: expression, returns a derivation or Pass
    terms <- split_sum(S)                                       # Linearity; each term is planned independently, in parallel
    for term in terms:
        c, core <- extract_constants(term)                      # Constant-class factors leave
        core <- merge_algebra(core)                             # exp(Q1)*exp(Q2) -> exp(Q1+Q2); x**p * x**q; rect*rect -> rect; (a/b)*b -> a
        loop (measure-decreasing, <= peel_budget):              # peel wrappers in NORMAL_ORDER (7.3) until a core is reached
            if table_hit(core) or special_core(core): break     # Gaussian / chirp (complete the square), Cauchy, Hermite, window
            peel one wrapper; if none applies: Pass
        record chain
```

Recognition cases (each is a `RegexFusion` family of 6.4, verified structurally):

| Case | Recognised as | Result |
| :--- | :--- | :--- |
| `catalog_f(alpha*t + beta)` | affine chain | `e**(-i*cb*w*beta/alpha) F(w/alpha)/abs(alpha)` (converted) |
| `e**(i*w0*t) * g(t)` | frequency shift (unit-modulus test) | `G(w - w0)` |
| `cos(w0*t) * g(t)`, `sin(w0*t) * g(t)` | modulation | `(G(w - w0) +- G(w + w0))/2` |
| `g(t) * g(t)` (equality marker) | square | closed **squared-window rows** when present (`(sin(a*t)/t)**2 = pi*a*tri(w/(2*a))`, `sech**2`), else `(1/(2*pi)) G*G` |
| `g(t) * h(t)` (no marker) | product theorem | **frequency-side convolution table**: Gaussian*Gaussian = Gaussian (variances add), Lorentz(a)*Lorentz(b) = Lorentz(a+b), rect*rect = tri, `delta`*anything = shift, comb*window = periodic extension, causal exp * causal exp = difference of exponentials; else numeric / FFT convolution (7.14) |
| `conv(g, h)`, `integrate(g(s)*h(t-s), s)` | convolution theorem | `G(w) H(w)` and, if the product is a table row, the convolution **has a closed form**: the engine *evaluates convolution integrals by transforming* |
| `t**n * g(t)` | frequency differentiation | `i**n G^(n)(w)`, differentiation by the derivative GST (10.1) |
| `diff(g, t, n)` | differentiation | `(i*w)**n G(w)` |
| `add(K, K)`, `add(S, K)` | linearity | termwise; **no split** if the sum's transformability differs from its parts' (7.7) |
| `sum_n g(t - n*T)` | periodization | comb of `G(2*pi*k/T)/T` (rung 9) |
| `g(t) * III_T(t)` | sampling | `(1/(2*pi)) G * ((2*pi/T) III_(2*pi/T)) = (1/T) sum_k G(w - 2*pi*k/T)` (7.9) |
| `H(t) * g(t)` | one-sided | if `g` is a catalog causal row use it; else `g * H` as a product with `1/(i*w) + pi*delta(w)`: **frequency-side convolution with a principal value** (Hilbert-transform pair) |

The recogniser **never expands blindly**: `cos(w0*t) -> (e**(i*w0*t) + e**(-i*w0*t))/2` is used only when no `cos` row applies; products of sums are expanded only when an expansion creates a table hit (cost-checked, 9.2).

---

## 7.6 `[TEC]` Distribution-valued transforms: function versus distribution typing

**Result type.** Every `TecResult` carries `value_type` (`Function`, `Distribution`, `Measure`, `Series`), a **singular set** (sorted points with orders: `delta(w - w0)` order 0, `delta'` order 1, `P.V. 1/w` at 0, `f.p. 1/w**2` at 0, comb: a lattice) and the space of 7.7. A result with an empty singular set and a locally integrable closed form is `Function`; otherwise `Distribution`. A `Series` is a comb (`2*pi*sum_k c_k delta(w - 2*pi*k/T)`) of a periodic signal.

**Atoms** (convention A, catalog rows): `1 <-> 2*pi*delta(w)`; `delta(t - t0) <-> e**(-i*w*t0)`; `t**n <-> 2*pi*i**n*delta^(n)(w)`; `H(t) <-> 1/(i*w) + pi*delta(w)` (= `-i*P.V.(1/w) + pi*delta`); `sign(t) <-> 2/(i*w)` (P.V.); `P.V. 1/t <-> -i*pi*sign(w)`; `1/t**2` (finite part) `<-> -pi*abs(w)`; `abs(t) <-> -2/w**2` (finite part); `abs(t)**(-s)` (`0 < s < 1`) `<-> 2*Gamma(1-s)*sin(pi*s/2)*abs(w)**(s-1)` (`s = 1/2`: `2*Gamma(1/2)*sin(pi/4) = sqrt(2*pi)`, the catalog row for `1/sqrt(abs(t))`); `e**(i*w0*t) <-> 2*pi*delta(w - w0)`; Dirac comb `III_T <-> (2*pi/T) III_(2*pi/T)(w)`. Homogeneous kernels at the poles of `Gamma` (`s = 1, 3, ...`) use the finite-part / logarithmic rows (F:P06.C08 *Homogeneity and tempered distributions*, 14 leaves); they are never extended by plugging `s` into the generic formula.

**Operation legality** (the rule that prevents invented answers):

| Operation | Defined when | Otherwise |
| :--- | :--- | :--- |
| `smooth * u` | smooth factor polynomially bounded with all derivatives (multiplier class) and `u in S'` | — (always) |
| `delta(w - c) * phi(w)` | `phi` smooth at `c`: `phi(c) delta(w - c)` | `E16062` if `phi` is itself singular at `c` |
| `u * v`, both singular | **disjoint singular supports** (conservative wave-front criterion) | `E16062`: `delta(w)*delta(w)`, `delta(w)*P.V.(1/w)`, `H(t)*delta(t)`, `(P.V. 1/t)**2` |
| `u conv v` | one has compact support; or `u in S'`, `v in S`; or both supported in half-lines bounded on the same side; or `L1 conv L1`, `L1 conv L2` | generalised convolution only if the product of transforms is defined (then `F{u conv v} = F{u} F{v}` is *used as the definition*) |
| pointwise evaluation of a `Distribution` | never | `E16065`: only pairing with a test function, or evaluation of its regular part with the singular set reported |
| sum | always; singular sets union | — |

**Regularisation (rung 13).** For `f` locally integrable of polynomial growth (`abs(f(t)) <= C (1 + abs(t))**N` at infinity; decided by the limits hand-off, 10.5) the transform exists in `S'` and equals `lim_(eps -> 0+) F{f * e**(-eps*abs(t))}` (Abel) or the Gauss limit `f * e**(-eps*t**2)`, taken **in `S'`**. When the damped function is a catalog row the limit is evaluated in closed form with the **Sokhotski-Plemelj** relations: `1/(eps + i*w) -> -i*P.V.(1/w) + pi*delta(w)` (so `H(t)` gives the catalog row), `1/(eps + i*(w - w0)) -> -i*P.V. 1/(w - w0) + pi*delta(w - w0)`. A signal with **real exponential growth** (`e**t`, `e**(t**2)`, `cosh(t)`) is *not* tempered: `E16062`, with a note recommending the Laplace engine ([`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md)); a growth `sin(t**2) * t**N` is tempered (oscillation) and handled by the chirp rows.

**Derivative route (the 163 activation leaves, 5.4).** For `f` with `f' in L1` and a transformable derivative, `F{f} = F{f'}/(i*w) + pi*F{f'}(0)*delta(w) + 2*pi*f(-inf)*delta(w)` (integration theorem plus the constant of integration; `F{f'}(0)` by a limits hand-off at `w = 0`). Example C verifies it on the sigmoid.

**Test-function pairing** (the distribution stamp, 8.4): `<F f, phi> = <f, F phi>` (bilinear pairing, convention-aware) for a deterministic family: Gaussians `e**(-s*w**2/2)` (`s` from the seed), Hermite-Gauss functions `h_n` (eigenfunctions of the transform with eigenvalue `(-i)**n` up to the convention constant, F:P06.C01 ordinal 599-600) and one **odd** function `w*e**(-w**2/2)` to expose a principal-value part that even tests cannot see.

---

## 7.7 `[TEC]` Region and convergence tracking: spaces, strips, decay

**The lattice of spaces** (`TecSpace`): `L1` (absolutely integrable), `L2`, `L1L2`, `Tempered` (`S'`), `Regularised` (defined only as a limit, 7.6), `Measure`, `Periodic` (`L1` of the circle), `Sequence` (`l1`, `l2`), `Formal` (series without convergence claim). Forward propagation (F:P06.C01 ordinals 601-606, 634-640):

| Input space | Transform lands in | Facts recorded |
| :--- | :--- | :--- |
| `L1` | bounded, uniformly continuous, tends to 0 (Riemann-Lebesgue), `abs(F) <= ‖f‖_1 * ka` | strip from the decay rate |
| `L2` | `L2` (Plancherel, `‖F‖² = (2*pi)**ca ‖f‖²`) | energy identity available (Parseval stamp) |
| `S'` (tempered) | `S'` | type may be `Distribution` |
| compact-support distribution (`E'`) | entire function of exponential type with polynomial growth on the real axis (Paley-Wiener-Schwartz) | `strip_sigma = +inf`; support hull recorded |
| `Periodic` (`L1(T)`) | `Series` (comb with coefficients `2*pi*c_k`) | decay of `c_k` from regularity (F:P06.C12 *Coefficient decay and regularity*) |
| `Sequence` (`l1`) | continuous `2*pi`-periodic function (DTFT) | period `2*pi` in `w` |
| `Measure` | bounded, uniformly continuous; positive-definite iff the measure is positive (Bochner) | spectral-density positivity check |

**Decay and smoothness duality** (ordinals 635-636): `f in C^n` with `f^(k) in L1` gives `abs(F(w)) <= C (1 + abs(w))**(-n)`; `t**n f in L1` gives `F in C^n`. The engine records `smooth_order` and `decay_order` on the result region (decay by the limits hand-off on `F`, smoothness from the derivative GST) and uses them for convergence of the **inversion integral**: `F = O(1/abs(w))` gives conditional convergence (Dirichlet, midpoint at jumps), `O(1/w**2)` absolute and a continuous `f` (I:P06.C02 ordinal 711).

**Analytic strip and support.** If `abs(f(t)) <= C e**(-sigma*abs(t))` then `F` is analytic in `abs(Im w) < sigma` (convention A: `abs(e**(-i*(u + i*v)*t)) = e**(v*t)`); compact support of `f` makes `F` entire; a causal `L2` signal has `F` analytic in the lower half plane `Im w < 0` (A), with the mirror statement for band-limited `F` and entire `f` (Paley-Wiener, ordinals 612-616). `TecRegion.strip_sigma` and the support hull record these; the **time-limited / band-limited duality** (a nonzero `f` and `F` cannot both have compact support, ordinal 678) is used as a consistency check: a plan that returns both compact is rejected by the stamp.

**Property conditions and sums.** Each rule of 7.3 has its space condition, and the engine **checks the sum's transformability, not just the parts'**: `1/(1 + t**2) - 1/(1 + t**2)`-style cancellations are folded by CSE before splitting; a sum whose parts are `Regularised` but whose total is in `L1` is planned as the total (so that the closed form of the total, not an artefact of the split, is stamped). A **derivative** of an `L1` function without `L1` derivative is transformed in `S'` (the distributional differentiation theorem is always valid); the result's space is `Tempered` rather than `L1`.

If no space is proven, the request is `E16062` (`FstUndefined`); a space proof that needs a peer fact (growth exponent, `F(0)`) that the peer cannot supply downgrades the space to `Unknown` and, in `strict` mode, raises `E16065`.

---

## 7.8 Discrete case: DFT/FFT algorithm selection, real/symmetric optimisations, exactness

**Request kinds.** `Dft` (length `N`, any `N >= 1`), `Dtft` (sequence; finite length `N` sampled at `M >= N` points with zero padding: `X_M[k] = X(e**(2*pi*i*k/M))`, resolution `2*pi/N` unchanged, F:P06.C14 *zero-padding*), `DftND`, `Czt` (spiral points, `O((N+K) log (N+K))`), `GroupFt` (`Z/N` is the DFT; the Boolean cube is the **Walsh-Hadamard transform**, additions only, exact on integers: F:P06.C18), `FourierSeries` (coefficients `c_k = (1/T) integral(0..T) f(t) e**(-2*pi*i*k*t/T) dt`; periodic `f` has the comb spectrum `2*pi sum_k c_k delta(w - 2*pi*k/T)`, typed `Series`).

**Cost model (model units = real flops, *target*, from the catalog counts F:P06.C15 ordinals 1224-1232):**

| Algorithm | Applies to | Cost formula |
| :--- | :--- | :--- |
| `Direct` | any `N` | `8*N**2 - 2*N` (`N**2` complex multiplications at 6 flops, `N*(N-1)` complex additions at 2 flops) |
| `Codelet` / `Winograd` | `N <= 16`, `N in {2,3,4,5,7,8,9,16}` | straight-line, no twiddle loads (cost table per `N`) |
| `Radix2` | `N = 2**m` | `5*N*log2(N)` |
| `Radix4` | `N = 4**m` | about `4.25*N*log2(N)` |
| `SplitRadix` | `N = 2**m`, `N >= 2` | exactly `4*N*log2(N) - 6*N + 8` |
| `MixedRadix` (Cooley-Tukey) | `N = N1*N2` | about `N*(N1 + N2 + 1)` complex multiplications with naive sub-DFTs, recursively minimised by DP over divisors |
| `GoodThomas` | `gcd(N1, N2) = 1` | true 2-D `N1 x N2` DFT, **no twiddle factors** |
| `Rader` | `N = p` prime | two FFTs of length `p - 1` (kernel FFT precomputed) + `p - 1` pointwise multiplications + `O(p)` additions |
| `Bluestein` | any `N` | three FFTs of a size `M >= 2*N - 1` (cheapest of `2^k`, `3*2^k`, `5*2^k`, ...) + `O(N + M)` chirp/pointwise multiplications |
| `RealPack` | real input | half of the complex cost (pack `z[n] = x[2n] + i x[2n+1]`, one length-`N/2` FFT, one post-pass; two real sequences with one complex FFT) |
| `FourStep` | `N = N1*N2`, `N >= four_step_min` (target `2**16`) | column FFTs, twiddle, transpose, row FFTs (cache- and communication-friendly) |
| `Pruned` | `K` outputs or `L` nonzero inputs | `O(N log K)` |
| `Nufft` | irregular points | `O(N log N + M (log(1/eps))**d)` (7.14) |

**Decision procedure.**

```
plan_dft(N, kind, wish, exactness, batch, layout):
    if exactness == ExactRing and N <= exact_n_max:  return ExactRing plan           # integer / cyclotomic arithmetic (below)
    if kind real:     use RealPack on N/2 (or DCT/DST/Hartley through a real FFT, 7.13)
    if N <= codelet_max:                                   return Codelet
    factor N = prod p_i**e_i
    if N = 2**m:                                           return SplitRadix (Stockham when out-of-place or strided; FourStep when N >= four_step_min)
    best <- DP over factorisations N = N1*N2: GoodThomas if gcd = 1 else MixedRadix, sub-DFTs planned recursively
    for each prime factor p > p_direct (target 13, or cost-model decided):
        sub <- Rader(p) if every prime factor of (p - 1) <= p_direct else Bluestein(p or N)     # smoothness of p-1 decides
    return argmin over {best, Bluestein(N), Direct} by the cost formulas above
```

*Worked decisions (model units, checked arithmetic):* `N = 1024`: `SplitRadix`, `4*1024*10 - 6*1024 + 8 = 34 824` (radix-2 would cost `51 200`). `N = 17` (prime, `p - 1 = 16` smooth): `Rader`: `2*168 + 16*6 + 64 = 496`, with `168` the split-radix cost of the length-16 FFT; `Direct` `8*289 - 34 = 2 278`; `Bluestein` (`M = 64`) `3*1 160 + 2*17*6 + 64*6 = 4 068`: **Rader wins by 4.6x over direct**. `N = 997` (prime, `p - 1 = 996 = 4*3*83`, largest prime factor 83 > `p_direct`): `Bluestein` with `M = 2048`: `3*77 832 + 2*997*6 + 2048*6 = 257 748` versus `Direct` `7 950 078` (30.8x) and a length-996 Rader sub-FFT of about `1.15` million: **Bluestein**. `N = 1000 = 8 * 125` with `gcd(8, 125) = 1`: `GoodThomas` (no twiddles). `Rader` agreed with the direct DFT exactly (difference `0.0` in double precision) on a length-5 test (`g = 2`) and `Bluestein` to `3.7e-15` on a length-7 complex test (`M = 16`).

**Real and symmetric optimisations.** Real input: `N` real numbers give `N/2 + 1` complex bins (`X[N-k] = conj(X[k])`, `X[0]` and `X[N/2]` real) at half the cost (`RealPack`); real-even / real-odd input yields real-even / imaginary-odd output (DCT / DST types through a real FFT of the same length with an index shuffle); two real sequences share one complex FFT; the Hartley transform of a real signal is `Re F - Im F`. These are *flag-driven* (`Real`, `Even`, `Odd` from 7.7), so a signal proven real by the symmetry stamp is transformed by the cheaper plan without a user hint.

**Exactness (the `FstExact` class).** (1) **`ExactRing`**: for integer input the DFT lives in the cyclotomic ring `Z[zeta_N]`; every Cooley-Tukey, Good-Thomas or direct step is a ring operation (a twiddle multiplication is a monomial shift with reduction modulo the cyclotomic polynomial), so the result is **bit-exact** in `phi(N)` integer coordinates, for `N <= exact_n_max` (target 64). For `N | 4` the ring is the Gaussian integers (twiddles `1, -i, -1, i`): *checked*, `x = [1, 2, 3, 4]` gives `X = [10, -2+2i, -2, -2-2i]` exactly, and Parseval `sum abs(x)**2 = 30 = 120/4` holds in integers; a **float FFT on integer input is already bit-exact for `N in {1, 2, 4}`** (all twiddles are `+-1`, `+-i`, intermediate magnitudes below `2**53/N`) and **not** for `N = 8` (twiddle `sqrt(2)/2`). (2) **`ExactConv`**: integer convolution (and polynomial / big-integer multiplication, F:P06.C15 ordinals 1258-1260) through the **number-theoretic transform** over primes `p = c*2**k + 1` (for example `998244353 = 119*2**23 + 1`, primitive root 3, *checked*) with CRT recombination; exact iff the result bound `min(L, M)*max abs(x)*max abs(y) < (product of primes)/2` (one prime covers results below `499 122 176`). (3) **`Float`**: IEEE with accurate twiddles, relative rms error `O(eps*sqrt(log N))` (worst case `O(eps*log N)`), versus `O(eps*sqrt(N))` for direct summation (ordinal 1252); the plan carries `err_bound = c * eps * sqrt(log2 N) * norm(x)` (target `c = 2`) with `err_is_rigorous = 0`. Quadratic Gauss sums are an exactness oracle: `sum_(n=0..N-1) e**(2*pi*i*n**2/N) = sqrt(N)(1 + i)(1 + i**(-N))/2` (F:P06.C14), *checked* for `N = 1..8` (for example `N = 7`: `i*sqrt(7) = 2.6457513i`, DFT sum `2.6457513i`).

**Fourier series, DTFT and group transforms** are *requests of the same planner*: coefficient formulas and the periodization/comb relations of 7.6 and 7.9; `Dtft` of a rational-exponential sequence is closed form (geometric `a**n -> (1 - a**N)/(1 - a*W**k)` for the DFT row, `1/(1 - a*e**(-i*w))` for the DTFT row) and is also the **Z-transform on the unit circle** when the region of convergence contains it (10.8).

---

## 7.9 Sampling, aliasing and Poisson summation

**Conditions** (F:P01.C01 ordinal 17, F:P06.C16, I:P01.C01 ordinal 28): *Shannon-Whittaker*: `F = 0` for `abs(w) > Omega` implies `f(t) = sum_n f(n*T) sinc((t - n*T)/T)` for `T <= pi/Omega`. *Sampling is periodisation in frequency*: `X(w) = (1/T) sum_k F(w - 2*pi*k/T)` (Poisson summation, convention A). A request that samples (`g * III_T`, an `fft` of samples of a symbolic `f`, a `Dft` request with a symbolic source) triggers the **aliasing check**: the planner asks for the band `Omega_eps` of `F` at tolerance `eps` and requires `T <= pi/Omega_eps`.

- *Essentially band-limited signals.* The default criterion is the amplitude criterion `abs(F(Omega_eps)) <= eps * abs(F(0))` (or the tail-integral criterion when a tail bound is available). *Computed*: for `e**(-a*t**2)` it gives `Omega_eps = sqrt(4*a*ln(1/eps))`; `a = 2`, `eps = 1e-10` gives `Omega_eps = 13.5723`, hence `T <= pi/Omega_eps = 0.231471`. The time-side support criterion `abs(f(t)) <= eps` gives `t_eps = sqrt(ln(1/eps)/a) = 3.39307`, record length `L = 2*t_eps = 6.78614`, hence `N >= L/T = 29.32`, rounded up to a fast length (30 or 32). *Checked*: with `N = 30` and `N = 32` samples, `dt*DFT` reproduces `sqrt(pi/a) e**(-w_k**2/(4a))` at the bins `abs(k) <= 8` to `2.5e-11` and `2.3e-11` (the aliasing + truncation floor is about `eps`).
- *Aliasing error at the band edge* for a signal whose spectrum decays algebraically: `e**(-1.5*abs(t))` has `F(w) = 3/(2.25 + w**2)`; at the Nyquist frequency `pi/T` the amplitude is `0.071893` for `T = 0.5` and `0.018731` for `T = 0.25` (relative to `F(0) = 1.3333`): halving `T` reduces the edge aliasing 3.8-fold only, which is why the engine reports **aliasing as a bound, not as zero**, for non-band-limited signals (`TecResult.err_bound`, flag `err_is_rigorous = 0` unless a proved tail estimate exists).
- *Poisson identities as checks and as closed forms* (F:P06.C16 ordinals 1261-1264): `sum_n e**(-a*abs(n)) = coth(a/2)` (`a = 1`: `2.163953`, both sides agree to the printed digits), `sum_n e**(-pi*t*n**2) = t**(-1/2) sum_k e**(-pi*k**2/t)` (`t = 0.7`: `1.2221051` both sides), `sum_n a/(a**2 + n**2) = pi*coth(pi*a)`; the series engine ([`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md)) is asked for the sum, the FST supplies the transform pair.
- *Discretisation of the continuous transform on a grid* (I:P06.C14 ordinals 1048-1049): `dt * dw = 2*pi/N`; truncation to `abs(w) <= N*dw/2` has time resolution `2*pi/(N*dw) = dt`; the trapezoidal inverse `f(x) ~ (dw/(2*pi)) sum_k F(k*dw) e**(i*k*dw*x)` is the **periodisation of `f` with period `2*pi/dw`**: the aliasing error is the image sum, avoided by `dw < 2*pi/(support length)`.

---

## 7.10 Windowing, leakage and time-frequency requests

**Window specification** (F:P06.C06, 38 leaves, N = 64 periodic windows; `WindowSpec { id, cg, enbw, bw3db, sidelobe_db, decay_db_oct }`): coherent gain `CG = a0`, equivalent noise bandwidth `ENBW = N * sum(w**2)/(sum w)**2` (bins), 3 dB bandwidth, highest sidelobe, sidelobe decay. The planner selects by **requirement**, not by name: minimise `ENBW` (best resolution/noise) subject to `sidelobe <= S`, or minimise sidelobe subject to `ENBW <= B`, or pick the flat-top window for amplitude accuracy (scalloping loss below 0.01 dB). Catalog values used (sidelobe dB, ENBW bins): rectangular (-13.3, 1.000), Bartlett (-26.5, 1.334), Hann (-31.5, 1.500), Hamming (-42.5, 1.363), Blackman (-58.1, 1.727), exact Blackman (-67.3, 1.694), Blackman-Harris 4-term (-92.0, 2.004), Nuttall (-93.3, 2.021), flat-top (-88.2, 3.770). *Decisions*: `S = -40 dB` gives Hamming (ENBW 1.363, not Hann); `-60 dB` gives exact Blackman (1.694; plain Blackman at -58.1 fails); `-80 dB` gives Blackman-Harris (2.004; flat-top has the larger ENBW 3.770). *Checked* (N = 64, direct sums): `ENBW(rect) = 1.0000`, `ENBW(Hann) = 1.5000`, `ENBW(Hamming 0.54/0.46) = 1.3628`; the scalloping loss at a half-bin offset is `-3.9215 dB` (rectangular; the `sinc(1/2)` limit is `-3.9224 dB`) and `-1.4236 dB` (Hann), matching the catalog's 3.92 dB and 1.42 dB. The leakage law (`abs(sin(pi*delta))/abs(sin(pi*(k - k0 - delta)/N))`, rectangular sidelobes 6 dB/octave) and **coherent sampling** (integer cycles in the record: no leakage) give the planner the *record length that removes leakage* when the frequency is symbolic and known.

**Short-time and joint distributions.** `Stft` with window `g`, hop `H`: perfect reconstruction by overlap-add needs the **COLA** condition `sum_m w(n - m*H) = const` (the periodic Hann window with `H = N/2` sums to exactly 1: *checked*, `[1.0, 1.0, 1.0, 1.0]`); the continuous inversion `f(s) = (1/(2*pi*‖g‖²)) iint V_g f(t, w) g(s - t) e**(i*w*s) dw dt` is the **adjoint scaling**: `V_g^* V_g = 2*pi*‖g‖_2² * I` (angular measure), used in 10.1. Gabor systems need `a*b <= 1` (frame) and cannot be an orthonormal well-localised basis at `a*b = 1` (Balian-Low); the Gabor limit `Delta_t * Delta_w >= 1/2`. The Wigner-Ville distribution, ambiguity function, Cohen class, wavelets (admissibility `C_psi = integral abs(Psi(w))**2/abs(w) dw < inf`), fractional Fourier transform (`F_a F_b = F_(a+b)`, `F_pi f(t) = f(-t)`, eigenfunctions the Hermite-Gauss functions with eigenvalue `e**(-i*n*alpha)`) and linear canonical transforms (composition = `2 x 2` matrix product of determinant 1; realisation chirp-multiply, FFT, chirp-multiply, `O(N log N)`) are planned as **kernel families**: closed forms for catalog signals (the Wigner distribution of a Gaussian is positive, of a linear chirp a delta ridge), otherwise a sampled realisation with the stated COLA / frame / aliasing checks. **Spectral estimation** (F:P06.C19): the periodogram is not consistent (its variance does not shrink with `N`), Welch averaging of `K` segments does; the planner chooses window, segment length and overlap from the leakage and variance targets.

---

## 7.11 Inverse selection: table, properties, partial fractions, residues, numerics, ill-posed problems

**The inverse ladder** (rungs 1-4, 15, 14, 13, 16-18 of 7.1):

1. **Table inverse**: native inverse PHF, then the reverse index (6.9).
2. **Property-based inverse**: the mirrored rules (`F**(-1){F(w - w0)} = e**(i*w0*t) f`, `F**(-1){e**(-i*w*t0) F} = f(t - t0)`, `F**(-1){F(a*w)} = f(t/a)/abs(a)`, `F**(-1){i*w*F} = f'`, `F**(-1){F'(w)} = -i*t*f`, division by `i*w` with the `pi*F(0)*delta` term, product to convolution and convolution to `2*pi*f*g`): the same rewrite system of 7.3 with the inverse leaves.
3. **Rational spectra** (rung 15; I:P06.C02 ordinals 705-708, I:P06.C03 70 leaves): `F` is rational in `s = i*w`; **improper** part gives `c*delta(t)` (`c = lim F(w)`, ordinal 705); **partial fractions in `s`** (PF engine) give terms `A/(a_k + i*w)**j -> A * t**(j-1) e**(-a_k*t)/(j-1)! * H(t)` for causal poles (`Re a_k > 0`), Heaviside cover-up `A_k = P(s_k)/Q'(s_k)` for simple poles; poles on both sides of the imaginary axis give the two-sided combinations (`1/(w**2 + a**2) -> e**(-a*abs(t))/(2*a)`); even rational spectra by the closed rows.
4. **Contour inversion** (rung 14; ordinals 694-704): for meromorphic spectra with `e**(-i*cb*w*t)` factors the planner **chooses the contour per regime of `t`** and calls the residue engine:

```
f(t) = ki * 2*pi*i * sigma * sum_{poles in the chosen half plane} Res[ F(w) * e**(-i*cb*w*t) ]
       upward (sigma = +1, counter-clockwise) iff cb*t < 0 ; downward (sigma = -1, clockwise) otherwise     (7.2)
```

   For convention A (`ki = 1/(2*pi)`): `f(t) = i * sum Res[F e**(i*w*t)]` for `t > 0` and `-i * sum Res` for `t < 0` (ordinals 694-695). **Arc-vanishing proof** (the planner's job, as in the IST): Jordan's lemma for `F -> 0` uniformly on the arc (`deg Q >= deg P + 1`), the bound `(pi/t) * max abs(F)`; `deg Q = deg P` adds the `c*delta(t)` term. **Delay** `e**(-i*w*T) F(w)` moves the switch from `t = 0` to `t = T` (ordinal 710). **Real-axis poles** give principal value plus half residues, `pi*i*Res`, with the boundary values `1/(w -+ i*0)` selecting causal or anti-causal parts (ordinals 701-702). **Branch cuts** (`(i*w)**(-alpha)`, `e**(-a*sqrt(i*w))`) use a Hankel-type contour: the integral along the cut is handed to the IST / numerics (ordinal 703, I:P06.C04). The reply of the residue engine is the pole list with orders and residues ([`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md)).
5. **Distribution spectra** (I:P06.C06, 34 leaves): `delta`, `P.V.`, comb and homogeneous spectra by table with the typing of 7.6.
6. **Numeric inversion** (rung 18, I:P06.C14, 27 leaves): grid inversion by IFFT with the relations of 7.9, **Filon-type quadrature** (error independent of `t*dw`, unlike plain Simpson), Gil-Pelaez and COS for characteristic functions, Talbot and Durbin / Crump contours for Fourier-Laplace pairs.
7. **Ill-posed inverse problems** (`ILL`, 113 leaves: phase retrieval, deconvolution, tomography, super-resolution, NUFFT inversion): *never* closed-formed by guess. The plan is a **regularised** estimator with the regulariser stated in the result: Wiener / Tikhonov `X_hat = conj(H) Y / (abs(H)**2 + lambda)` for deconvolution (the plain inverse filter `Y/H` is refused where `abs(H)` falls below a threshold: `E16062` with the regularised alternative), filtered back-projection with the ramp filter for the Fourier slice, minimum-phase factorisation by the Paley-Wiener log-integral criterion for phase problems. Stamp: `Quadrature` plus the residual norm; never `RoundTrip`.

**Dirichlet and Gibbs policy** (I:P01.C01 ordinals 17-27; container section 9: `InvFourierEmitter`). A closed-form inverse is the **Dirichlet midpoint** `(f(t+) + f(t-))/2` at jump discontinuities (flag `Midpoint`); a truncated or sampled band-limited inversion overshoots a jump `Delta` by `(1/pi) Si(pi) - 1/2 = 0.0894899` (*computed*, `Si(pi) = 1.8519371`) times `Delta`. With `suppress_gibbs = 1` the Fejer weights `1 - abs(w)/W` (or Lanczos sigma factors) are applied: the Fejer mean of a non-negative function stays non-negative (ordinal 27). *Checked* on `f = 1` for `abs(t) < 1` (`F = 2 sin(w)/w`, cut-off `W = 40`): the truncated inversion at `t = 1 - pi/W` gives `1.08898` (maximum over a scan `1.08904`, the Gibbs value `1.0895` for `W -> inf`), the Fejer inversion has maximum `0.97508 < 1` (and smooths the jump: its value at `t = 1` is `0.4961` versus `0.5005` for the truncation). The container's `InvFourierGibbsWarning` (E8155) and `InvFourierDirichletViolation` (E8154) travel in the details of `E16062` / `E16065`.

---

## 7.12 Multidimensional separability, radial reduction and n-D FFT

n-D rules (F:P02.C01 ordinals 89-101; F:P06.C09, 51 leaves; I:P06.C15, 34 leaves): `F{f}(k) = integral f(x) e**(-i*k.x) d^n x`, inverse `(2*pi)**(-n) integral F e**(i*k.x) d^n k`; affine `F{f(A*x + b)}(k) = e**(i*k.(A**(-1) b)) F(A**(-T) k)/abs(det A)`; gradient/divergence/curl/Laplacian symbols (4.6).

- **Separability.** A hash-cons factorisation of the signal into factors over *disjoint variable subsets* (`prod_j f_j(x_j)`) gives `prod_j F_j(k_j)`, each factor planned independently and in parallel; separable spectra invert the same way (I:P06.C15, ordinal 1103). A quadratic form `e**(-x^T M x)` (`M` symmetric positive definite) gives `pi**(n/2) det(M)**(-1/2) e**(-k^T M**(-1) k / 4)` (the matrix engine supplies the inverse and determinant). *Checked*: `f(x, y) = e**(-(x**2 + 2*y**2))` has `F(1, 2) = (pi/sqrt(2)) e**(-(1/4 + 4/8)) = 1.0493346` (quadrature of the product `1.0493346`).
- **Radial reduction.** `f(x) = g(abs(x))` gives `F(k) = (2*pi)**(n/2) abs(k)**(1 - n/2) integral(0..inf) g(r) J_(n/2 - 1)(abs(k)*r) r**(n/2) dr` (ordinal 100): a **Hankel-transform request** of order `n/2 - 1` with weight `r**(n/2)`, handed to [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md); closed forms for Gaussians, exponentials, shells and spherical functions are the F:P06.C09 rows.
- **Slice and partial transforms.** Fourier slice theorem `F_1D{R f(theta, .)}(w) = F_nD(w*theta)` (ordinal 101); a transform along some axes only (`partial Fourier inversion`, I:P06.C15 ordinal 1102) is planned as a batched 1-D plan over the remaining axes.
- **n-D FFT.** Row-column method, cost `N1*N2*log2(N1*N2)` times the 1-D constant (ordinal 1243), vector-radix variants save about 25 % in 2-D; each axis is planned independently by 7.8 (a `1000 x 1024` array uses `GoodThomas`/`MixedRadix` on one axis and `SplitRadix` on the other); circulant / block-circulant matrices (BCCB) are diagonalised by the n-D DFT.

---

## 7.13 Special families: one-sided kernels, Hilbert, characteristic functions, groups

- **Cosine, sine, Hartley transforms** (F:P06.C10): `F_c f(w) = integral(0..inf) f(t) cos(w*t) dt = (1/2) F{f_even}(w)` and `F_s f(w) = integral(0..inf) f(t) sin(w*t) dt = (i/2) F{f_odd}`-type relations, i.e. the **symmetry rung** reduces them to the two-sided transform of the even / odd extension; Hartley `cas(w*t) = cos + sin`: `H = Re F - Im F` for real `f`; their discrete versions (DCT, DST) reuse the real-FFT plans (7.8).
- **Hilbert transform and analytic signal**: symbol `-i*sign(w)` (ordinal 98), `H^2 = -I`; the analytic signal has spectrum `2 H(w) F(w)` (one-sided); band-limited signals keep their band (ordinal 693).
- **Characteristic functions** (F:P02.C04, F:P06.C11, 75 leaves): `phi_X(w) = E[e**(i*w*X)] = F{f_X}(-w)`; for sums of independent variables `phi_S = prod phi_(X_i)`; lattice laws invert by an N-point IFFT of samples of `phi` (I:P06.C14, ordinal 1052). The registry marks these requests with `cb = +1` (7.2) so that the table rows, written for `e**(+i*w*x)`, are not converted twice.
- **Group Fourier analysis** (F:P06.C18, 28 leaves): finite abelian groups (characters), `Z/N`, Boolean functions (Walsh-Hadamard, exact), Pontryagin duality; non-abelian cases are *recognised and bound*, not transformed.

---

## 7.14 Numeric fallback ladder with error control

Reached when no closed form exists, the wish is `Numeric`, or the cost model prefers it. The ladder selects the method **class and the error target**; the **concrete rule** (nodes, weights, kernels, error terms) is owned by the functional-approximation tree (10.7).

| Level | Method | Chosen when | Error control |
| :-: | :--- | :--- | :--- |
| N0 | closed form evaluated | exists | exact (stamp inherited) |
| N1 | **FFT of samples**: grid from 7.9, plan from 7.8 | smooth, decaying signal; many output frequencies | `err = aliasing tail + truncation tail + rounding`; tails from closed forms or from limits-engine asymptotics; rigorous only for proved tails |
| N2 | **adaptive Gauss-Kronrod** for `integral f e**(-i*w*t) dt` at isolated `w`, with extrapolation | few `w`, mild singularities | local `abs(K - G)` estimate, global sum |
| N3 | **oscillatory quadrature**: Filon / Levin / Ooura sine-cosine rules between zeros | `f` slowly varying times `e**(i*w*t)` with large `w*T` | extrapolation of partial integrals; error independent of `w*dt` |
| N4 | **chirp-z (Bluestein) zoom** | narrow frequency band at high resolution | as N1 on the zoomed grid |
| N5 | **NUFFT** type 1/2/3 (gridding, oversampled FFT; ES kernel `phi(z) = exp(beta*(sqrt(1 - z**2) - 1))`, width `w = ceil(log10(1/eps)) + 1`, `beta = 2.3*w`) | irregular sample or frequency points | kernel-width law: about one digit per point of width |
| N6 | **regularised inversion** (Wiener / Tikhonov / filtered back-projection) | `ILL` requests | residual norm and the stated `lambda`; never rigorous |
| N7 | n-D: separable FFT, Genz-type cubature for non-separable, quasi-Monte Carlo above `d = 7` (deterministic seeds) | `ContND` without closed form | cubature difference or MC standard error with the seed stated |

Numeric results are stamped `Quadrature`, carry `err_bound`, and `err_is_rigorous = 0` unless a proved estimate exists (a decaying-tail bound, the Dirichlet tail bound `2*g(X)` for monotone `g`). A **second method of a different family** (N1 versus N2) independently verifies every numeric result at the target tolerance.

---

# 8. COMPOSITION, CONVENTIONS, REGIONS & VERIFICATION

## 8.1 Result composition over the tree

| Combinator | Value / form | Convention | Type / space | Region | Exactness |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `c * f` | `c * F` | same | same | region of `F` | same |
| `f + g`, `f - g` | `F +- G` | **converted to one** (the request's) | type join (`Function` + `Distribution` = `Distribution`); space = the space proven for the **sum** (7.7) | **union** of excluded-point sets, **intersection** of guards and strips (`min` of `strip_sigma` for the **centred** strips of the Fourier and Hankel engines; Laplace intersects intervals of `Re s`, Z intersects annuli, Mellin intersects `(alpha, beta)` strips: 3.2) | weakest of the terms |
| shift / modulation / scale / reversal / conjugation | 7.3 formulas | same | same | shifted/scaled frequency set; `strip_sigma` scales by `1/abs(alpha)`; support hull moves | same |
| derivative `g^(n)` | `(-i*cb*w)**n G` | same | space may drop to `Tempered`; type may become `Distribution` | same; `decay_order` drops by `n` | same |
| weight `t**n g` | `G^(n)/(i*cb)**n` | same | smoothness of `F` raises by `n`; `strip_sigma` unchanged | same | same |
| product `g h` | `ki (G conv H)` | same | `L2*L2 -> L1`-type output; legality table of 7.6 | support hull of the convolution = sum of hulls | `Symbolic` only if a closed convolution row exists |
| convolution `g * h` | `G H / ka`-scaled | same | space by the table of 7.3 | intersection of regions; support hull = sum | same |
| periodization / sampling | comb / aliased sum (7.9) | same | `Series` / `Periodic` / `Sequence` | frequency lattice `2*pi*k/T` | `Symbolic`; numeric images carry the aliasing bound |
| duality | `(2*pi)**ca f(-w)` | same | space of the dual side | reflected region | same |
| piecewise signal | sum over pieces (finite pieces give entire `F`) | same | `Function`/`Distribution` by piece | `strip_sigma = +inf` for compact pieces | same |
| window product `w(t) g(t)` | `ki (W conv G)` | same | band-limited `G` becomes non-band-limited (time-limited / band-limited duality) | `strip_sigma = +inf` | same |
| inverse of a spectrum | table/rule/contour/numeric (7.11) | same | `Function` almost everywhere + `Midpoint` flag at jumps | causal support if poles on one side | same |

## 8.2 Regions, supports, analyticity

Every result carries a **`TecRegion`**: a sorted union of intervals for the frequency (or time, for an inverse) variable, the guard nodes (`a > 0`, `Re a > 0`, `T > 0`), the analyticity half-width `strip_sigma`, the support hull and a branch flag. Sources of excluded points: poles of closed forms (`1/w`, `csch(pi*w)`, `1/sin`), finite-part singularities, leaf `DomainGuard`s, boundary values `1/(w -+ i*0)`. A request that **evaluates at an excluded point** (a `Distribution` at its singular set, `F(0)` of `1/(i*w) + pi*delta(w)`) is not evaluated: the emitter returns the regular part and the singular set, or raises `E16065` in `strict` mode. Inverse results carry the **time-domain support** deduced from the pole structure (all poles in one half plane: causal / anti-causal) and the Dirichlet `Midpoint` flag.

## 8.3 Convention policy (replaces the constant-of-integration policy)

| Policy | Meaning | Default for |
| :--- | :--- | :--- |
| `Requested` | the result is rewritten in the request's convention by 7.2 (no label left implicit) | all symbolic requests |
| `Native` | the result keeps the convention of the matched catalog row and records it | numeric requests where conversion is a pure rescaling (`FstConfig.native_ok = 1`) |
| `Unitary` | convention C/B enforced for operator-norm statements (adjoints, energy) | adjoint plans (10.1), Parseval stamps |

The catalog texts carry convention tags (`convention A unless noted`, `(convention B)`); the engine **strips** the tag from the leaf program at instantiation and re-attaches the request's label. A plan whose operands were converted records every conversion `(leaf, from, to)` in the trail, so a result can be re-expressed without recomputation; `E16064` when a conversion is not defined.

## 8.4 `[TEC]` Verification stamps (soundness contract)

**Contract:** a result leaves Stage E only with a stamp other than `Unverified`.

| Stamp | How it is earned | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with all guards satisfied, constants bound, convention converted by 7.2 | catalog trust (the catalog itself is checked back by the build-time test 18.4) |
| `RoundTrip` | the result is transformed back by the **opposite-direction engine through a different rule set** (the mirrored inverse property rules of I:P01.C01 and the mirror of the *core* row, never the same reverse-index entry used to derive it) and compared with the input after canonicalisation (a.e. equality, `Midpoint` at jumps, distribution equality); when symbolic equality is inconclusive, `n_points` deterministic sample points are compared with a numeric inverse (N2/N3) | symbolic or numeric proof of invertibility on the region |
| `Parseval` | for `L2` results: `integral abs(f)**2 dt` versus `(2*pi)**(-ca) integral abs(F)**2 dw` (both sides closed form through the IST, or numeric); for the DFT: `sum abs(x)**2 = (1/N) sum abs(X)**2` (**exact integers** for `ExactRing`) | energy consistency, catches wrong scale factors (a missing `2*pi`) |
| `Pairing` | `<F f, phi> = <f, F phi>` for a deterministic test-function family including one odd function (7.6) | the stamp for `Distribution` results |
| `Quadrature` | the defining integral at `n_points` frequencies by an independent quadrature (G7-K15, Filon) at the same tolerance, or produced by one | value correct to `err_bound` |
| `Symmetry` | parity / Hermitian / reality flags of the result agree with the signal's (real `f` implies `F(-w) = conj(F(w))`, real-even implies real-even, ...); support-hull and analyticity consistency (not both compact) | cheap necessary condition; **never sufficient alone** |
| `ProvenNone` | `E16062` case with the cited reason (non-tempered growth, undefined product) | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

**Forward / inverse consistency checks** (the round-trip contract of the two-root tree): (1) `F**(-1) F f = f` (a.e.; midpoint at jumps); (2) `F F**(-1) G = G`; (3) **idempotent conversion**: converting a pair `A -> B -> A` returns the original text and weights (property test of 7.2); (4) **duality**: `F{F{f}} = (2*pi)**ca f(-t)`, hence `F**4 = (2*pi)**(2*ca) * I` (unitary conventions: `F**4 = I`, spectrum `{1, -i, -1, i}`, ordinals 599-600); (5) **Parseval** with the convention constant of the registry table; (6) **mirror integrity** at build time (only for engines with an inverse catalog: Fourier, Laplace, Z; 3.2): every `MIR` leaf equals the forward row with the sides swapped (447 of the 507 verbatim; the 60 pipe-truncated ones are reported, 5.4); (7) **reverse-key uniqueness**: a reverse probe with several candidates must give equal results after conversion, else a catalog defect is reported.

A **stamp failure** (round trip mismatch beyond `tol_stamp`, Parseval defect, pairing defect, two quadratures disagreeing) discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16063` (never in a wrong answer). Stamp checks are independent per result and run as parallel tasks. The checks used by the worked examples of section 17 all pass within the stated quadrature tolerance of each example.

## 8.5 Branch-, sign- and normalisation-sensitive identities

Identities valid only on a branch or under a convention are **guarded rewrites**: `sqrt(pi/a)` takes the principal branch for complex `a` with `Re a > 0` (guard `Re a > 0`, `branch = 1`); the chirp row `e**(i*a*t**2) <-> sqrt(pi/a) e**(i*pi/4) e**(-i*w**2/(4*a))` is for `a > 0` (for `a < 0` the phase `e**(-i*pi/4)` and `sqrt(pi/abs(a))`: the guard picks the row, nothing is analytically continued silently); `sign(w)` versus the principal-value `1/(i*w)` are the *same* distribution written two ways (`2/(i*w) = -2*i/w` P.V.); `H(0)`, the `rect` boundary value and every jump value are *almost-everywhere* conventions, with `1/2` as the Dirichlet midpoint; `sinc(x) = sin(x)/x` and `sinc_norm(x) = sin(pi*x)/(pi*x)` are distinct heads (canonicalised in 4.2); `ln(abs(t)) <-> -pi/abs(w) - 2*pi*gamma_E*delta(w)` carries the finite-part definition of `1/abs(w)`. Two different closed forms of a spectrum (`pi*delta(w) - i*pi*csch(pi*w)` versus the derivative-route form) are **equivalent results** when the pairing stamp holds; the verify step compares as distributions, not as text.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Memoized transform DAG**: results are cached by hash-cons id of `(signal, variable, convention, space request, wish, tol)` in `FstMemoCache` (L0 per-lane / L1 shared sharded); a repeated sub-transform reached from two parents is planned once. One spectrum is shared by `F{f}`, `F{f'} = i*w*F{f}`, `F{t*f} = i*F'` requests on the same `f`.
- **FFT plan cache ("wisdom")** keyed by `(N, kind, norm, dtype, layout, batch)`. Plan choice uses the **cost model only** (no run-time timing) so that cold and warm builds are byte-identical; measured tuning may be run offline and fed back as a table that is part of the plan hash. Twiddle tables are shared by all plans of the same `N` and sign; split-radix and Stockham plans of one length share them.
- **Hoisting** of loop-invariant requests (4.4); **batching** of loop-variant transforms (one batched plan over rows/frames, strided without copies).
- **Round-trip and normalisation elimination**: `ifft(fft(x))` with matching norms is `x` (kept only if the length/padding agree); `fft(ifft(X))` likewise; scale factors from conventions (`1/N`, `sqrt(N)`, `2*pi`) are **folded into one multiplication** at the end of the chain.
- **Fused spectral operators**: `ifft(fft(x) * H)` (convolution, filtering, spectral derivative, Poisson solve) becomes one plan with the kernel spectrum `H` precomputed when `H` is a constant or a closed-form symbol; zero-padding is not materialised (pruned input, `Pruned` plan).
- **Dead-bin elimination**: only a few output bins used: direct evaluation (Goertzel-type recurrence, `O(N*K)`) when `K < c*log2(N)`, else `FFT`; `Pruned` when `K` outputs or `L` nonzero inputs with `O(N log K)`.
- **Real-signal and symmetry exploitation** (7.8) is applied automatically from flags.
- **Dead transform elimination**: a result unused, or whose region proves a zero (odd signal times an even window integrated, zero-width support), is removed.

## 9.2 Cost model and method dispatch

The planner estimates, per rung, `cost(r) = c_match(r) + P_pass(r) * (cost of the rest) + c_verify(r)`; the order of 7.1 is the default because `c_match` grows along it. Dispatch decisions that matter:

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| exact table hit, any wish | `Table` | `O(1)`, stamped `Tabulated` |
| symbolic or `Both` wish | full ladder | closed form required |
| `Numeric` wish, closed form available and cheap | evaluate the closed form | `O(1)` per frequency, exact |
| `Numeric`, symbolic signal, **many** output frequencies | sampled FFT plan (N1) with aliasing/truncation bound | one FFT amortises `O(N log N)` over `N` frequencies |
| `Numeric`, **few** frequencies, smooth decaying signal | adaptive G-K at each frequency (N2), or Goertzel on samples | `N*K` beats `N log N` when `K` is small |
| `Numeric`, large `w*T` oscillation | Filon / Levin / Ooura (N3) | error independent of `w*dt` |
| convolution `conv(x, h)` lengths `L <= M` | direct `L*M` complex multiplications versus FFT `3*(N/2)*log2(N) + N` with `N >= L + M - 1` (power of two or smooth) | *computed*, `M = 1000`: `L = 8, 16` direct (`8 000`, `16 000` versus `16 384`); `L = 32` direct (`32 000` versus `35 840`, `N = 2048`); `L = 36` FFT (`36 000` versus `35 840`); breakeven at `L = 36` (model units) |
| long input stream, short filter | overlap-save/add with block `N ~ 4*M .. 8*M` | per-sample cost `N log2 N/(N - M + 1)` minimised (F:P06.C15 ordinals 1255-1257) |
| `N` prime, `p - 1` smooth | `Rader` | 7.8 |
| `N` prime or with large prime factor, `p - 1` not smooth | `Bluestein` | 7.8 |
| integer inputs, exact result required | `ExactRing` (small `N`) / `ExactConv` (NTT + CRT bound check) | 7.8 |
| inverse, ill-posed (class `ILL`) | regularised numerics only, never a closed form | 7.11 |
| `E16062` proved | no search of the proved-negative space | negative stamp |

**Default budgets** (*target*, not measurements): ladder budget 256 rung applications and 5 ms planning wall time per request on a worker lane; `peel_budget` 16 wrappers per signal; `n_points` 16; `tol_stamp` 1e-9; `exact_n_max` 64; `codelet_max` 16; `p_direct` 13; `four_step_min` `2**16`; `duality_depth` 1; hand-off wait deadline 50 ms before the plan proceeds without that rung (`E16068` recorded only if the rung was mandatory). Exceeding the *ladder or wall* budget raises `E16067` and leaves the numeric fallback available.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consed sub-signals are shared across requests. Before planning each signal the **simplifier** performs only spectrum-preserving rewrites: constant folding, `exp(Q1)*exp(Q2) -> exp(Q1+Q2)`, `rect(t/T)*rect(t/T) -> rect(t/T)`, power combination, cancellation of common factors in rational signals (gcd), `delta(c*t) -> delta(t)/abs(c)`, merging nested affine arguments (7.3). Expansion (`cos -> exponentials`, product of sums) only when it creates a table hit. Every rewrite is **region-aware**: `sin(t)/t` has a removable singularity at `0` (value `1`, from the limits engine), recorded as a hole of measure zero; a rewrite never turns an `L1` signal into a non-`L1` one by cancellation of a singular term.

## 9.4 `[TEC]` Transform cost units and budgets shared with the sibling engines

Cost units: one **table probe** = 1; one **rung application** = 8; one **real flop** of a numeric plan = `1/64` (so that symbolic and numeric costs compare in the same currency); FFT cost formulas are those of 7.8 in real flops. The budget names `ladder_budget`, `peel_budget`, `n_points`, `tol_stamp`, `duality_depth`, `handoff_deadline` and the convention default policy are TEC fields of `TecConfig` (section 14); the Laplace, Z, Mellin and Hankel engines reuse them and add only their own method budgets (Bromwich contour nodes, Laurent radius, strip width, Bessel order range).

---

# 10. CROSS-ENGINE HAND-OFFS

## 10.0 `[TEC]` The hand-off protocol

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow the protocol of the IST (the sibling transform engines reuse it unchanged):

```vetra
$struct: TecHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # TecPeer: 0 Deriv, 1 PartialFractions, 2 Limits, 3 Series, 4 Integral, 5 Residue, 6 FuncApprox, 7 Solve,
                              #          8 FactorExpand, 9 Matrix, 10 Laplace, 11 Z, 12 Mellin, 13 Hankel, 14 Sequences, 15 Fourier (used by the siblings)
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16068; 0: the rung is simply skipped
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache for the next one. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals. Peer file names follow the `<catalog>-shadow-tree-engine.md` convention.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) |
| 3 | Series engine | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) |
| 4 | Integral engine | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) |
| 5 | Residue engine | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../../math/functional-approx/functional-approx.md) |
| 10-13 | Sibling transforms | [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md) |
| 14 | Sequences engine | [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), catalog [`sequences.md`](../../math/sequences/sequences.md) |

## 10.1 Derivative GST: property proofs, parameter derivatives, and the exact adjoint rules

**Direction 1 (FST asks).** (a) `f'` and `f^(n)` for the **derivative route** of 7.6 and for checking the differentiation theorem on a concrete signal; (b) `F^(n)(w)` of a *result expression* for the weight rule `F{t**n f} = i**n F^(n)` (differentiation in the frequency variable of the closed form); (c) **parameter derivatives** of a closed-form spectrum. The wire types are the IST's `DerivRequest`/`DerivReply` ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.1).

**Parameter derivatives and the Leibniz certificate.** `d/dp F{f(t; p)}(w) = F{d f/dp}(w)` (differentiation under the integral sign) holds when `d f/dp` is dominated by an integrable majorant uniformly in a neighbourhood of `p`. The FST reports the certificate to the GST:

```vetra
$struct: FstLeibnizPlan {
    u32 inner_request;          # request for F{d f/dp}, planned by the FST like any request (or the closed form differentiated directly)
    u8  conditions_ok;          # 1: certificate below holds
    u8  certificate;            # 0 closed form differentiated directly, 1 dominated convergence (majorant found), 2 L2 / distributional (S' derivative always valid), 3 none
}
```

For a closed-form result the GST differentiates the result expression itself (certificate 0): *checked*, `F(w; a) = sqrt(pi/a) e**(-w**2/(4a))`, `dF/da = F * (-1/(2a) + w**2/(4*a**2))`, at `a = 2`, `w = 1.5` this is `-0.103474344` and the central difference of the defining integral gives `-0.103474344` (difference `1.0e-11`). The class summary exports `depends_on_param` so the GST knows which `$param` fields a spectrum depends on.

**Direction 2 (the GST asks): the exact adjoint rules.** A transform is **linear**, so the gradient of a transform output is a transform of the cotangent: the adjoint of `T` is `T^*` with respect to the stated inner products. The FST publishes the adjoint as an explicit plan (`adjoint_plan`) so that the GST never differentiates through an FFT kernel. **Convention of cotangents (stated once):** for a real loss `L` and a complex output `X`, `X_bar = dL/dRe X + i dL/dIm X`; for a complex input `x_bar = A^H X_bar`; for a *real* input `x_bar = Re(A^H X_bar)`; inner products are `<a, b> = Re sum conj(a_k) b_k` (discrete) and Lebesgue measures `dt`, `dw` (continuous).

| # | Operator | Adjoint (exact) | Verified |
| :-: | :--- | :--- | :--- |
| 1 | continuous `T_(ca,cb)` (kernel `ka*e**(i*cb*w*t)`) | `T^* g(t) = ka * integral g(w) e**(-i*cb*w*t) dw = (2*pi)**ca * T^(-1) g` : **A: `2*pi*T^(-1)`; B, C unitary: `T^* = T^(-1)`; D: `2*pi*T^(-1)`** (derivation: `ka/ki = (2*pi)**ca`) | Gaussian test below |
| 2 | DFT with forward scale `s` (`F = s*W`, `W[k,n] = e**(-2*pi*i*k*n/N)`) | `F^H = s*conj(W) = N*s**2 * F^(-1)` : **`Backward` (s=1): `N * IDFT` (the un-normalised conjugate-kernel sum); `Ortho`: `IDFT`; `Forward` (s=1/N): `IDFT/N`** | defect `9.1e-15` (N = 12, complex random vectors) |
| 3 | inverse DFT (`IDFT = F^(-1)`) | `(F^(-1))^H = (F^H)^(-1) = F / (N*s**2)` : `Backward`: `(1/N) * DFT` | follows from 2 |
| 4 | `rfft` (real `x` of length `N` to bins `0..N/2`) | `x_bar = s * Re( sum_(k=0..N/2) X_bar_k * e**(2*pi*i*k*n/N) )`: **zero-pad the half spectrum to `N` bins, no Hermitian mirroring, conjugate kernel** | `-5.783445273` both sides (N = 8) |
| 5 | `irfft` (Hermitian half spectrum `X_0..X_(N/2)`, output real, scale `s_i`, `Backward`: `1/N`) | `X_bar_k = (w_k * s_i) * rfft(g_bar)_k`, `w_0 = w_(N/2) = 1`, `w_k = 2` for `0 < k < N/2`; **the imaginary parts of bins 0 and N/2 get zero cotangent** (the transform discards them) | `2.040554385` both sides (N = 8) |
| 6 | spectral multiplier `y = IDFT(M * DFT(x))` | `x_bar = IDFT(conj(M) * DFT(y_bar))` (**multiplier conjugate, i.e. correlation instead of convolution**); `M_bar_k = (DFT y_bar)_k * conj(X_k) / N` | `-0.615020999` both sides for `x`, `M` (N = 8) |
| 7 | convolution `y = h * x` | `x_bar = corr(h, y_bar)` = convolution with the conjugate-reversed `h`; in the dual domain `conj(H) * Y_bar`; symmetric for `h` | follows from 6 |
| 8 | window / diagonal | the same diagonal (real window) or its conjugate; the DFT frame operator `W_w = F diag(w)` has adjoint `diag(w) F^H` | — |
| 9 | STFT `V_g`, overlap-add pair | continuous: `V_g^* V_g = 2*pi*‖g‖_2² I` (angular `dw` measure; the Moyal / inversion formula, F:P06.C17 ordinals 1293-1294); discrete with COLA window: adjoint of `STFT` = **overlap-add of the inverse-FFT frames weighted by the analysis window**, un-normalised; the *inverse* divides by `sum_m w(n - m*H)**2` (WOLA) | COLA check in 7.10 |
| 10 | pad / crop / `fftshift` / index permutation | crop / zero-pad / `ifftshift` / the inverse permutation (orthogonal) | — |
| 11 | n-D transform, axis-wise | tensor product of the 1-D adjoints (apply the rule per axis) | follows from 2 |
| 12 | fractional FT `F_alpha`, LCT `L(a b; c d)` | `F_alpha^* = F_(-alpha)`, `L^* = L(d -b; -c a)` (unitary up to the stated constant) | composition law of F:P06.C17 ordinal 1323-1324 |
| 13 | loss on magnitude `L(abs(X)**2)` | `X_bar = 2 * dL/d(abs(X)**2) * X` (then rule 2/4) | — |

*Checked in pure Python*: for the continuous rule 1, take `f = e**(-t**2/2)` (so `F f = sqrt(2*pi) e**(-w**2/2)`) and `g(w) = e**(-w**2)`: `<F f, g> = integral (F f) g dw = 2*pi/sqrt(3) = 3.6275987`, and `<f, F^* g> = integral f * (integral g e**(i*w*t) dw) dt = 3.6275987` (quadrature agrees to `4e-14`), with `F^* = 2*pi*F^(-1)` in convention A. The adjoint plan is emitted as an `FT_ADJOINT` op (12.5) pointing at the **same FFT plan with the conjugate kernel and the scaled constants above**, so an `ifft(M * fft(x))` layer costs two transforms forward and two backward with no extra kernel code.

## 10.2 Integral engine: defining integrals, Parseval integrals, branch-cut contours

The IST ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) hands integrals of transform-kernel shape to the FST as `TransformRequest{kind = 1 (Fourier) or 2 (InvFourier)}`; the FST answers with `TransformReply{expr, strip_of_convergence}` where the strip is the analyticity strip `abs(Im w) < strip_sigma` of 7.7 (the whole real line when `strip_sigma = 0`). In the other direction the FST calls the IST for: (a) the **defining integral** on a table miss (rung 17; the request is `integral(-inf..inf) f(t) e**(-i*w*t) dt` with `w` a parameter, wish `Both`); (b) the integrals `integral abs(f)**2` and `integral abs(F)**2` of the **Parseval stamp**; (c) the branch-cut line integral of a Hankel-type inversion contour (7.11). **Cycle guard**: the FST never calls the IST for an integral that the IST produced from the FST in the same plan (the `request_id` chain has depth 2); an IST-origin request that misses the table is answered by the numeric ladder, not re-sent.

## 10.3 Residue engine (closed-contour inversion)

The FST **owns the contour decision and the arc-vanishing proof** (7.11) and asks the residue engine only for poles and residues, using the IST's wire types (`ResidueRequest`, `ResidueReply`; contour 0 upper semicircle, 1 lower semicircle, 5 indented for a real-axis pole):

```vetra
$struct: ResidueRequest { u32 f; u32 var; u8 contour; u32 param; u8 want; u64 tc; }   # f = F(w) * e**(-i*cb*w*t), w the variable, t a symbolic parameter
# want = 1: individual (location, order, residue_expr) so that the t-dependence stays symbolic; one call per half plane serves every t regime
```

The poles of `F(w) e**(-i*cb*w*t)` do not depend on `t` (the exponential is entire), so **one request per half plane** yields residue expressions `residue_expr` containing `e**(-i*cb*w_k*t)`; the FST assembles `f(t)` per regime using the formula of 7.11 and the sign rule `cb*t < 0`. Reply failures (`status != 0`: essential singularity on the contour, non-isolated singularity) fall to numerics.

## 10.4 Partial-fractions engine (rational spectra and signals)

Rational spectra in `s = i*w` and rational signals go to the partial-fractions engine through the IST's `PfRequest` (`field = 1` complex linear factors over the splitting field, `hermite_first = 0`, `want` = decomposition); the FST maps each returned term to a catalog row (`A/(a + i*w)**j -> A*t**(j-1) e**(-a*t)/(j-1)! H(t)`, `1/(w**2 + a**2)` rows for conjugate pairs) and sums by linearity; the poles of the denominator fix the causality of the result (7.2). The *rational-signal* direction (`1/(t**2 + a**2)`, `1/(a + i*t)**n`) uses the Cauchy rows and the residue engine with the roles of `t` and `w` exchanged. A rational spectrum with a **real-axis pole** is not decomposed blindly: the `P.V.` / boundary-value policy of 7.11 decides first.

## 10.5 Limits engine (regularity, growth, endpoint values)

The FST uses the limits engine ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md); wire types `LimitRequest`/`LimitReply`) for: (a) `F(0)` and `F'(0)` (the `pi*F(0)*delta(w)` term of the integration rule; moments and centroid, F:P06.C01 ordinals 658-661); (b) the **growth test** `abs(f(t)) <= C (1 + abs(t))**N` (leading exponent `leading_exp` of `abs(f)` at `+-inf`, which decides tempered versus non-tempered, 7.6); (c) the **decay order** of `F` as `abs(w) -> inf` (the rate used for convergence of the inversion integral and for the Riemann-Lebesgue statement, 7.7); (d) removable singularities (`sin(t)/t` at `0`, `1/(1 - e**(-i*w))` poles); (e) the regular part of a distribution at its singular point.

## 10.6 Series and sequences engines

([`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md)) Uses: (a) closed-form **Poisson sums** and the sums that Fourier series evaluate (`sum 1/k**2 = pi**2/6` from the sawtooth series, F:P06.C12 *Series values and sums from Fourier series*); (b) the **convergence theory of Fourier series** (Dirichlet, Dini, Jordan, Fejer; coefficient decay from regularity, F:P06.C12 *Convergence theory*, 25 leaves) delegated for the sequence-side facts (`c_k` decay rate, summability, Abel/Cesaro means); (c) closed-form **DTFT sums** `sum a_n e**(-i*w*n)` (geometric, polynomial-geometric); (d) **Laurent coefficient extraction**: the inverse DTFT `x[n] = (1/(2*pi)) integral(-pi..pi) X e**(i*w*n) dw` is a Laurent coefficient on `abs(z) = 1` (the Z engine owns it, 10.8); (e) asymptotics of `f(t)` for `t -> inf` from the singularities of `F` (Darboux/Watson: a pole at `w = i*a` gives `e**(-a*t)`, ordinal 712) and of `F` near `w = 0` (Tauberian, ordinal 713); (f) stationary-phase asymptotics (ordinals 714-715), where the stationary points come from the solve engine. Wire type: the IST's `SeriesRequest`/`SeriesReply`.

## 10.7 Functional-approximation tree (numeric methods, regularised inversion)

The numeric rules of 7.14 are owned by the functional-approximation tree ([`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)). The FST uses the IST's `QuadRequest`/`QuadReply` with `regularity = 2 (oscillatory)` and `aux = w` for N2/N3, plus two FST-specific requests (**PENDING CONVENTION** names):

```vetra
$struct: FstGridRequest {       # N1 / N5: choose grid, window, kernel for a sampled realisation
    u32 kernel;                 # evaluable signal (a plan handle)
    f64 omega_eps; f64 t_eps;   # band and extent from the tail criteria of 7.9
    u8  dim; u8  irregular;     # 1: nonuniform points (NUFFT kernel design: width ceil(log10(1/eps)) + 1)
    f64 tol_abs; f64 tol_rel;   # the ERROR TARGET
}
$struct: FstRegularRequest {    # N6: Tikhonov / Wiener / filtered back-projection for ILL requests
    u32 forward_op;             # the forward operator plan (FFT-based)
    u32 data; f64 lambda;       # lambda = 0: ask the peer to select it (L-curve / discrepancy), deterministic seed
    u8  rule;                   # 0 Tikhonov, 1 Wiener (noise-to-signal ratio), 2 filtered back-projection (ramp), 3 truncated SVD in the spectral basis
    u64 seed;
}
```

Replies carry the estimate, the error estimate, the evaluations used and `rigorous` (only for proved bounds). The FST owns the **target** (`tol_*`), the **regularity hints** (oscillation frequency, breakpoints, support) and the **independent verification** (a second method of a different family). Rational approximation of a *measured* spectrum (vector-fitting style, then partial-fraction inversion by 7.11) is the same tree's Pade/rational-fit rows.

## 10.8 Sibling transform engines (Laplace, Z, Mellin, Hankel)

All four share the TEC (3.2); the relations used by the FST:

| Sibling | Relation | Direction |
| :--- | :--- | :--- |
| **Laplace** ([`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md)) | for a causal `f` with abscissa `sigma0 < 0`, `F(w) = L(i*w)` and `f(t) = (1/(2*pi*i)) integral(c - i*inf..c + i*inf) L(s) e**(s*t) ds` (I:P06.C02 ordinal 704); for `sigma0 >= 0` the Fourier transform of `f` exists only as a **regularised** value (`Re a = 0` boundary, 7.6) and growing signals (`e**(a*t) H(t)`, `a > 0`) are **not transformable** here: `E16062` with a Laplace hand-off (`f(t) e**(-c*t)` is the Fourier-transformable object on the Bromwich line `Re s = c`) | both ways: the Laplace engine calls the FST for `L(i*w)` on the imaginary axis; the FST asks it for causal rows |
| **Z / inverse Z** ([`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md)) | `DTFT(x)(w) = X_Z(z)` at `z = e**(i*w)` iff the region of convergence contains the unit circle; the inverse DTFT is the Laurent coefficient on `abs(z) = 1` | `Dtft` requests are answered by the Z engine when the sequence is a rational-exponential family; the FST owns the finite-length `DFT` samples |
| **Mellin** ([`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md)) | `F{f}` of a power law / homogeneous kernel is a Mellin value of a trigonometric kernel (`2*Gamma(1-s)*sin(pi*s/2)`); the Mellin transform on the line `Re s = sigma` is the Fourier transform of `f(e**u) e**(sigma*u)` (F:P06.C10 *Mellin and Laplace relations*, 11 leaves) | the FST asks Mellin for homogeneous-kernel gamma factors; Mellin asks the FST for the Fourier-line form |
| **Hankel** ([`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md)) | radial n-D transform of order `n/2 - 1` (7.12) | FST -> Hankel; Hankel asks the FST for the n-D origin of a radial request |

Wire types are the IST's `TransformRequest`/`TransformReply` (kinds 0 Laplace, 1 Fourier, 2 InvFourier, 3 InvLaplace, 4 Mellin, 5 Hankel, 6 Z, 7 InvZ). The FST answers kinds 1 and 2; for kinds 0, 3-7 it is the caller. Cycle guard: `request_id` chains of depth 2.

## 10.9 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of a predicate / of a phase derivative | breakpoints of a piecewise signal, stationary points for stationary-phase asymptotics (I:P06.C02 ordinals 714-715), real roots of a denominator on the axis |
| Factor/expand engine | factorisation over `Q(params)`, completing the square | denominators for class `R`, Gaussian/chirp exponents (`a*t**2 + b*t + c`), expansions that create table hits |
| Matrix engine | circulant / Toeplitz structure, inverse and determinant of a quadratic-form matrix | circulant diagonalisation (`C = F**(-1) diag(F c) F`, F:P06.C14), Toeplitz embedding in a `2N` circulant (`O(N log N)` matrix-vector product), `det`/`M**(-1)` for the n-D Gaussian (7.12) |

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `fst_summary(def_id, typed_ast_hash, fwd_tree_sha, inv_tree_sha)`. A callee used as a signal is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; recursion iterates `depends_on_param` to a fixed point (monotone, finite lattice).
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's FST, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; a **forward or inverse tree epoch/SHA change** (new or patched rule) invalidates exactly the FSTs that used a changed leaf (the FST records `rule` ordinals; the patch lists retired ordinals); a **peer SHA change** invalidates the plans that used that peer's rules; a change of the **default convention** or of the **FFT cost table** invalidates all plans keyed with the old value.
- **Cache keys** include both tree SHA-256 values and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one FST per instantiation; rule programs are shared through the trees' hash-consing; FFT plans and twiddle tables are shared per `(N, kind, norm)`.
- **Stale numeric results**: a plan that fell to a sampled or quadrature realisation records its tolerance, grid and seed; changing any of them invalidates only that plan.

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, depends_on_param, plan handles
    ClassFstSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params }
for each $ppl P:
    stages = P.stage_list
    for each maximal stage run  [fft | ifft]* -> pointwise symbol -> [ifft | fft]*:
        build one SpectralOperator { symbol, fwd/inv pair, norms, axes, padding }      # cancels transforms, folds scales, hoists the symbol
```

- **LTI classes** (impulse response `h(t; params)`, method `H(w)`): the class summary records the closed-form frequency response, its pole set and its causality; `d H/d param` is available analytically through the Leibniz plan (10.1) rather than by differentiating a numeric FFT; the **adjoint** of the filtering method is the conjugate-multiplier filter (10.1 rule 6/7).
- **Spectral PDE steppers** (`u_(n+1) = ifft(exp(-nu*k**2*dt) * fft(u_n))`): the symbol is a closed form in `k`, hoisted out of the time loop; the diffusion/heat kernels, Poisson and Helmholtz solves are the F:P06.C20 rows. For a **quadratic nonlinearity** `u*u` computed in physical space, the product theorem (7.3) turns it into a frequency-side convolution, and the **aliasing condition of 7.9** requires padding to `M >= 3*N/2` (the 3/2 rule) before transforming back; the plan inserts the pad/crop and keeps `Pruned` plans, so the user writes the product and gets the dealiased one.
- **Round-trip elimination across calls**: `ifft(fft(x))` split over several functions is cancelled when summaries show matching length and norm.
- **Window / filter-bank classes**: `WindowSpec` constants (7.10) are exported so downstream plans use `ENBW` and COLA facts at compile time.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `fst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `fst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `fst_region` | `(request_id)` | matched signal | no |
| `fst_rung[k]` | `(request_id, technique, attempt)` | region; sub-request results | no |
| `fst_convert` | `(leaf, from_conv, to_conv)` | matched leaf | no (pure, memoised) |
| `fst_plan_dft` | `(N, kind, norm, exact, layout, batch)` | cost table | no (pure, cached) |
| `fst_handoff[e]` | `TecHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `fst_verify` | `(result_id)` | result; opposite-direction plan | no |
| `fst_summary` | `(def_id, tree_shas)` | callee summaries (`$handle`) | no |
| `fst_plan` | `(def_id, request, wish, tol, convention, O)` | verified results | no |
| `fst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `PartialFractions` and `Contour` on a rational spectrum) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache. Independent **terms of a sum** and independent **axes of an n-D transform** are independent tasks.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per pair of tree SHAs |
| FFT plan / twiddle table publish | 1 atomic release store | once per `(N, kind, norm)` |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15 % for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16067` with `queue_full` detail), never unbounded growth. Hand-off tasks use their own bounded ring per peer. FFT planning of one length is a single-flight task: concurrent requests for the same `(N, kind, norm)` wait on one `$handle`.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains; twiddle tables and FFT kernels follow the same rule.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic path** (iterative radix-2, or `Bluestein` for other lengths; sampled quadrature for continuous requests) while the optimised plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `FT_*` opcode group in the block **`0xE0..0xEF`** (**PENDING CONVENTION**: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`; the GST proposes `0x70..0x7F`, the IST `0x80..0x8F`, limits `0x90..0x9F`, series `0xA0..0xAF`, residues `0xB0..0xBF`, partial fractions `0xC0..0xCF`, sequences `0xD0..0xDF`; this spec takes `0xE0..0xEF`; Laplace `0xF0..0xFF`, Z `0x0100..0x010F` (extended `u16` block), Mellin `0x0110..0x011F`, Hankel `0x0120..0x012F`, functional approximation `0x0130..0x013F`).

| Opcode | Name | Meaning |
| :-: | :--- | :--- |
| `0xE0` | `FT_EVAL_CLOSED` | evaluate a closed-form spectrum program at a frequency |
| `0xE1` | `FT_CONV` | convention remap (`c`, `m` of 7.2) applied to a program or buffer |
| `0xE2` | `FT_PROP` | property chain step (shift / scale / modulation / derivative) |
| `0xE3` | `FT_DIST` | distribution result: singular set + `pair(phi)` entry |
| `0xE4` | `FT_DFT_DIRECT` | direct / codelet DFT |
| `0xE5` | `FT_FFT_SR` | split-radix / radix-2/4 FFT kernel call |
| `0xE6` | `FT_FFT_MIXED` | mixed-radix / Good-Thomas stage |
| `0xE7` | `FT_RADER` | Rader prime-length stage |
| `0xE8` | `FT_BLUESTEIN` | chirp-z / Bluestein stage |
| `0xE9` | `FT_REAL_PACK` | real-input packing / post-pass, Hermitian storage |
| `0xEA` | `FT_WINDOW` | window multiply (table id) / COLA overlap-add |
| `0xEB` | `FT_NUM_QUAD` | oscillatory quadrature / NUFFT call |
| `0xEC` | `FT_REGION_GUARD` | guard on region membership (singular set, aliasing condition) |
| `0xED` | `FT_ADJOINT` | adjoint plan entry (10.1) |
| `0xEE` | `FT_STAMP` | round-trip / Parseval / pairing check (debug and strict builds) |
| `0xEF` | `FT_ND_SEP` | separable n-D driver over axes |

- **Tier-2**: stencils for `FT_FFT_SR` butterflies and the length-`N <= 16` codelets (copy-and-patch with twiddles patched in), `FT_WINDOW`, `FT_REAL_PACK`.
- **Tier-3**: closed forms enter the sea-of-nodes graph (vectorization, LICM, strength reduction); butterflies are vectorized across the batch dimension and across independent sub-transforms; spectral operators are fused (11.1).
- **Deopt**: a guard on region membership (`FT_REGION_GUARD`) that fails (evaluation at a singular point, aliasing condition violated by a runtime sampling rate) raises `$deopt` to Tier-1, which evaluates the regular part / the safe plan; the plan is re-specialized in the background.

## 12.6 Determinism

FST node numbering is the AST id; region dense indices are assigned in post-order; sets are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `FstTechnique` value among *verified* results, then smallest expression node count, then hash-cons id), never by completion order; spot-check points, test-function parameters and Monte Carlo streams come from a **deterministic PRNG seeded by (node id, plan hash)**. **FFT plans are bit-reproducible**: plan choice from the cost model only, twiddle tables computed once per `(N, sign)` in extended precision and rounded, a fixed summation order inside each butterfly stage, parallel splitting only along independent sub-transforms and batch entries (never reordering a floating-point reduction), so results do not depend on lane count. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, FFT KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [frequencies]) -> value` (closed form evaluated, or transform program) with its **convention label**, result type and (for `Symbolic` wishes) the expression handle; `Distribution` results expose `pair(phi)` and the singular set instead of a pointwise value | region guard (`FT_REGION_GUARD`) and error `E16065` on violation |
| Derivative GST | `FstLeibnizPlan` and **adjoint plans** (10.1), summaries | `conditions_ok` certificate; exact scales of 10.1 |
| Weights Update & Backpropagation Engine ([`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)) | adjoint plans for spectral layers (`ifft(M * fft(x))`, Fourier-neural-operator layers, STFT front ends); parameter gradients of closed-form kernels | rule 5/6/9 scales of 10.1; real-input conventions stated |
| Symbolic algebra / simplifier | expression handle + convention + type + region + stamp | stamp is never upgraded |
| `$std::signals`, `$std::advmath` solvers | FFT plans (`DftPlanInfo`), window specs, sampling facts, spectral operators | `err_bound`, `err_is_rigorous`, exactness class, seed |
| Documentation / query tooling | the technique trail (`--emit=ft-trace`) | deterministic order |

## 13.2 VIR `ft.*` group (PENDING CONVENTION)

`ft.eval_closed`, `ft.conv` (convention remap), `ft.prop` (property step), `ft.dist` (distribution result with `pair`), `ft.dft_direct`, `ft.fft_sr`, `ft.fft_mixed`, `ft.rader`, `ft.bluestein`, `ft.real_pack`, `ft.window`, `ft.num_quad`, `ft.region_guard`, `ft.adjoint`, `ft.stamp`, `ft.nd_sep`. These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*` and the IST's `integ.*` groups; they map one-to-one onto the opcodes of 12.5.

---

# 14. PUBLIC API (`$std::tree::fourier::shadow`)

```vetra
at $env:$path::$default <- "std.tree.fourier" get { "FourierTree", "FourierTreeBuilder", "FourierEmitter", "FFTFallback",
                                                     "InvFourierTree", "InvFourierEmitter", "IFFTFallback", "FourierEpochGuard", "ExprDag" }

$struct: TecConfig {                        # shared by the five transform engines (TEC budgets and policies, 9.4)
    $field: u16 ladder_budget;              # rung applications per request (default 256, target)
    $field: u8  peel_budget;                # property wrappers peeled per signal (default 16)
    $field: u8  n_points;                   # sample points / test functions of a stamp (default 16)
    $field: f64 tol_stamp;                  # stamp tolerance (default 1e-9)
    $field: u8  duality_depth;              # default 1
    $field: u32 handoff_deadline_us;        # hand-off wait (default 50_000)
    $field: u8  strict;                     # 1 = space/domain uncertainty is an error
    $field: u8  convention_policy;          # 8.3: Requested / Native / Unitary
    $field: u8  allow_unverified;           # 1 = publish Unverified results (flagged, never cached in L1)
}

$struct: FstConfig {
    $field: TecConfig tec;
    $field: TecConvention convention;       # default A (ca = 1, cb = -1)
    $field: u32 max_region_nodes;           # safety cap, default 4_194_304
    $field: u32 inline_budget;              # callee inline threshold (VIR cost units)
    $field: u8  allow_numeric_fallback;     # sampled / quadrature realisation when the symbolic ladder fails
    $field: u8  numeric_first;              # 1 = enable the numeric-first rules of 9.2
    $field: u8  suppress_gibbs;             # 1 = Fejer weights on truncated band-limited inversion (7.11)
    $field: u8  exact_n_max;                # largest N planned in ExactRing (default 64)
    $field: u8  codelet_max;                # default 16
    $field: u8  p_direct;                   # largest prime handled by a direct sub-DFT (default 13)
    $field: u32 four_step_min;              # default 65536
    $field: f64 dft_eps;                    # tail criterion eps of 7.9 (default 1e-10)
    $field: u32 lanes_pow2;                 # 2^k matching lanes
    $field: u32 max_eval_text_bytes;        # $eval text cap
}

$cls: "TecConventionRegistry" {             # 7.2; shared with the sibling engines (their own kernels register here)
    $static $method: "standard"() -> TecConventionRegistry;                                # labels A-E, DFT norms
    $mtd:"convert"($self_ref, &TecResult r, &TecConvention to) -> Result[TecResult, FstError];   # E16064 on a missing atom rule
    $mtd:"scales"($self_ref, &TecConvention c) -> (f64 ka, f64 ki);
    $mtd:"close_up"($self_ref, &TecConvention c, f64 t) -> bool;                           # contour direction, cb*t < 0
}

$cls: "TecPairIndex" {                      # forward PHF + reverse index (6.9)
    $mtd:"lookup_fwd"($self_ref, u32 key32, u8 shape) -> Option[RuleRef];
    $mtd:"lookup_rev"($self_ref, u32 key32, u8 shape) -> Option[RuleRef];
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "FstRuleAutomaton" {                  # compiled RegexSet of transitions
    $static $method: "compile"(&FourierTree fwd, &InvFourierTree inv, &RegexLimits limits) -> $handle[Result[$own FstRuleAutomaton, FstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];                                                                                         # RegexSet.matches
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_shas"($self_ref) -> ($arr[u8], $arr[u8]);
}

$cls: "FourierShadowTree" {                 # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[FstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"region_of"($self_ref, u32 request_node) -> &TecRegion;
    $mtd:"summary"($self_ref) -> &FunctionFstSummary;
}

$cls: "FstBuilder" {
    $static $method: "new"(&FourierTree fwd, &InvFourierTree inv, &FstRuleAutomaton automaton, FstConfig cfg) -> FstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[FourierShadowTree, FstError]];          # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[FourierShadowTree, FstError]];                # regex lexer path
}

$cls: "FstDftPlanner" {                     # 7.8
    $static $method: "new"(FstConfig cfg) -> FstDftPlanner;
    $mtd:"plan"($self_ref, u32 n, u8 kind, u8 norm, u8 exact, u32 batch, u8 layout) -> DftPlanInfo;      # cost model only; deterministic
    $mtd:"cost"($self_ref, u32 n, u8 algo) -> u64;
}

$cls: "FstPlanner" {
    $static $method: "new"(&FourierTree fwd, &InvFourierTree inv, &FstPeers peers) -> FstPlanner;
    $async $mtd:"plan"($self_ref, &FourierShadowTree fst, u32 request_node, FstWish wish, f64 tol, u64 tc) -> $handle[Result[FstPlan, FstError]];   # stages D-E
}

$struct: FstPeers {                         # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle partial_fractions; $field: $handle limits; $field: $handle series; $field: $handle sequences;
    $field: $handle integral; $field: $handle residue; $field: $handle func_approx;
    $field: $handle laplace; $field: $handle z; $field: $handle mellin; $field: $handle hankel;
}

$cls: "FstEmitter" {
    $static $method: "new"(&FourierEmitter fwd, &InvFourierEmitter inv) -> FstEmitter;
    $async $mtd:"emit_vir"($self_ref, &FstPlan plan, u64 tc) -> $handle[Result[$buf[u8], FstError]];                         # ft.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &FstPlan plan, u64 tc) -> $handle[Result[$buf[u8], FstError]];                    # Tier-1 FT_* ops (0xE0..0xEF)
    $async $mtd:"emit_fft_kernels"($self_ref, &FstPlan plan, u64 tc) -> $handle[Result[$arr[u32], FstError]];                # Tier-2/3 kernel ids
    $async $mtd:"emit_adjoint"($self_ref, &FstPlan plan, u64 tc) -> $handle[Result[FstPlan, FstError]];                      # adjoint plan of 10.1
}

$cls: "FstAsyncService" {                   # query-cached async front
    $static $method: "start"(&FourierTree fwd, &InvFourierTree inv, FstPeers peers, FstConfig cfg) -> FstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionFstSummary, FstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, FstWish wish, f64 tol, u64 tc) -> $handle[Result[FstPlan, FstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, FstWish wish, f64 tol, u64 tc) -> $handle[Result[FstPlan, FstError]];     # $eval path, canonical-hash cached
    $async $mtd:"transform"($self_ref, TransformRequest req, u64 tc) -> $handle[Result[TransformReply, FstError]];              # IST-facing: kinds 1 and 2
    $async $mtd:"leibniz_plan"($self_ref, u32 request_node, u32 wrt, u64 tc) -> $handle[Result[FstLeibnizPlan, FstError]];       # called by the derivative GST
    $async $mtd:"adjoint_plan"($self_ref, u64 plan_hash, u8 mode, u64 tc) -> $handle[Result[FstPlan, FstError]];                  # called by the derivative GST
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                    # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> FstPlanGuard;                                                                        # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> FstStats;
}

$cls: "FstPlanGuard" {                      # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &FstPlan;
}

$struct: FstStats { u64 functions; u64 requests; u64 phf_hits; u64 rev_hits; u64 regex_candidates; u64 regex_verified; u64 conversions; u64 handoffs;
                    u64 handoff_timeouts; u64 closed_forms; u64 distributions; u64 fft_plans; u64 numeric_plans; u64 stamp_failures; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `fst_request_lifecycle_fsm`

```vetra
$struct: $state_fst_unseen        { $id: 0; u64 def_id; }
$struct: $state_fst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_fst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_fst_region        { $id: 3; u32 requests; u32 singular_points; }
$struct: $state_fst_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_fst_converting    { $id: 5; u32 leaf; u8 from_label; u8 to_label; }
$struct: $state_fst_awaiting      { $id: 6; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_fst_verifying     { $id: 7; u32 result_id; u8 stamp_kind; }
$struct: $state_fst_planned       { $id: 8; u32 n_results; u64 cost_estimate; }
$struct: $state_fst_emitted       { $id: 9; u64 plan_hash; }
$struct: $state_fst_stale         { $id: 10; u64 old_plan_hash; u32 pins; }
$struct: $state_fst_failed        { $id: 11; str error_code; u32 node; }

$stmac: ($name <- "fst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fst_unseen;

    $transition: ($from <- &$state_fst_unseen,      $to <- &$state_fst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_fst_classifying; }
    $transition: ($from <- &$state_fst_classifying, $to <- &$state_fst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_fst_matching; }
    $transition: ($from <- &$state_fst_matching,    $to <- &$state_fst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_fst_matching; }
    $transition: ($from <- &$state_fst_matching,    $to <- &$state_fst_region,      $guard <- (all_levels_matched == true))     { $current_state <- &$state_fst_region; }
    $transition: ($from <- &$state_fst_region,      $to <- &$state_fst_planning,    $guard <- (region_done == true))            { $current_state <- &$state_fst_planning; }
    $transition: ($from <- &$state_fst_planning,    $to <- &$state_fst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_fst_planning; }
    $transition: ($from <- &$state_fst_planning,    $to <- &$state_fst_converting,  $guard <- (convention_mismatch == true))    { $current_state <- &$state_fst_converting; }
    $transition: ($from <- &$state_fst_converting,  $to <- &$state_fst_planning,    $guard <- (conversion_done == true))        { $current_state <- &$state_fst_planning; }
    $transition: ($from <- &$state_fst_planning,    $to <- &$state_fst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_fst_awaiting; }
    $transition: ($from <- &$state_fst_awaiting,    $to <- &$state_fst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_fst_planning; }
    $transition: ($from <- &$state_fst_planning,    $to <- &$state_fst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_fst_verifying; }
    $transition: ($from <- &$state_fst_verifying,   $to <- &$state_fst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_fst_planning; }
    $transition: ($from <- &$state_fst_verifying,   $to <- &$state_fst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_fst_planned; }
    $transition: ($from <- &$state_fst_planning,    $to <- &$state_fst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_fst_failed; }
    $transition: ($from <- &$state_fst_planned,     $to <- &$state_fst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_fst_emitted; }
    $transition: ($from <- &$state_fst_emitted,     $to <- &$state_fst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_fst_stale; }
    $transition: ($from <- &$state_fst_stale,       $to <- &$state_fst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_fst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8141..E8152` ([`fourier-tree-container.md`](./fourier-tree-container.md) section 13: `FourierRuleNotFound` E8141, `FourierDomainViolation` E8142, `FourierNonIntegrable` E8146, `FourierNoClosedForm` E8151, `FourierDuplicateRuleKey` E8152, ...) and `E8153..E8164` ([`inv-fourier-tree-container.md`](../inv-fourier/inv-fourier-tree-container.md) section 13: `InvFourierRuleNotFound` E8153, `InvFourierDirichletViolation` E8154, `InvFourierGibbsWarning` E8155, `InvFourierCatalogCorruptError` E8160, ...) are *tree-lookup* errors and are carried unchanged inside `FstError` details; regex `E9290..E9299` (carried inside `FstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails; the IST's `E16001..E16008`, the residue engine's `E16021..E16028` and the other peers' blocks when a peer reply fails. The FST's own errors use the assigned block **`E16061..E16068`**; `E16069..E16070` are **left unused** for later FST extensions (`E16071` and above belong to the Laplace engine).

> **PENDING CONVENTION**: `FstError` -> `E16061..E16068` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16061..E16068")
$enum: FstError : u16 {
    FstNoMethod,            # E16061: ladder exhausted with no closed form and numeric fallback disabled; Opaque signal without @ft_rule; ILL request without a regulariser
    FstUndefined,           # E16062: transform/inverse does not exist in the requested space (non-tempered growth, divergent inversion integral under strict Dirichlet), or a distributional operation is undefined (product of singular distributions at one point, convolution without a support condition, plain inverse filter at a zero of H)
    FstVerifyFailed,        # E16063: every candidate result failed its stamp (round trip / Parseval / pairing mismatch, two quadratures disagree)
    FstConventionError,     # E16064: unknown or unlabelled convention, a row/atom with no conversion rule, or operands of one theorem in conflicting conventions
    FstDomainViolation,     # E16065: a Distribution evaluated at its singular set, result outside its region at run time, aliasing/sampling condition violated (7.9) in strict mode, or a required space/guard could not be established in strict mode
    FstTextError,           # E16066: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    FstBudgetExceeded,      # E16067: ladder budget, wall-time budget, FFT size / memory cap, build-queue backpressure or region-size cap exceeded
    FstHandoffFailed        # E16068: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: FstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }      # rung = FstTechnique where the failure occurred (255 = n/a)
$struct: FstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| `fourier(exp(t**2), t)`, `fourier(exp(a*t), t)` with real `a > 0` (real exponential growth, not tempered) | `E16062` with a Laplace-engine note |
| `delta(w) * delta(w)`, `delta(w) * pv(1/w)`, `H(t) * delta(t)`, `pv(1/t)**2` | `E16062` (7.6) |
| plain deconvolution `Y/H` where `H` has a zero, or phase retrieval without a regulariser | `E16062` / `E16061`; the regularised plan is suggested |
| round trip or Parseval or pairing mismatch beyond `tol_stamp` | `E16063`; candidate discarded, ladder continues first |
| `F_A{...}` mixed with `F_C{...}` operands and a missing atom rule, or an unlabelled row | `E16064` |
| evaluating `F{1}(0)` (a `2*pi*delta(w)` result) or `F{H}(0)` pointwise | `E16065` (regular part and singular set returned in the detail) |
| sampling interval `T > pi/Omega_eps` requested under `strict` | `E16065` at plan time |
| `$eval` text too long / un-lexable | `E16066` |
| 256 rung applications used without a verified result | `E16067` (numeric fallback still available) |
| mandatory residue / partial-fraction / peer call timed out | `E16068` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { FstDir, FstReqKind, FstNodeKind, FstMatchSource, FstTechnique, FstExact, FstWish, FstAlgo, FstFlag, FstError,
               TecSpace, TecValueType, TecStampKind, TecFreqKind, TecDftNorm },
    $struct: { FstNodeHot, FstNodeCold, TecConvention, TecRegion, TecStamp, TecResult, FstStep, DftPlanInfo, FstPlan, FunctionFstSummary,
               TecConfig, FstConfig, FstStats, TecHandoff, FstLeibnizPlan, FstGridRequest, FstRegularRequest, FstErrorDetail, FstMatchError, FstPeers,
               $state_fst_unseen, $state_fst_classifying, $state_fst_matching, $state_fst_region, $state_fst_planning, $state_fst_converting,
               $state_fst_awaiting, $state_fst_verifying, $state_fst_planned, $state_fst_emitted, $state_fst_stale, $state_fst_failed },
    $obj:    { TecConventionRegistry, TecPairIndex, FstRuleAutomaton, FourierShadowTree, FstBuilder, FstDftPlanner, FstPlanner, FstEmitter,
               FstAsyncService, FstPlanGuard },
    $stmac:  { fst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (Simpson with 2e4..6e5 panels over finite truncations, direct DFT, exact Gaussian-integer arithmetic, Rader and Bluestein implemented from the catalog formulas, test-function pairing, direct window sums); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — a class with a `$param` field: spectrum, Parseval energy and a parameter derivative

```vetra
$cls: "GaussPulse" {
    $field: $param[float64] a;                                                          # width parameter, a > 0 assumed by the guard
    $mtd:"spectrum"($self_ref, f64 w) -> c64 { $ret fourier(exp(-self.a * t**2), t, w); }
    $mtd:"energy"($self_ref) -> f64 { $ret integrate(exp(-self.a * t**2)**2, t, -$inf, $inf); }      # Parseval route
    $mtd:"d_spectrum"($self_ref, f64 w) -> c64 { $ret diff(fourier(exp(-self.a * t**2), t, w), self.a); }
}
```

| id | request / flat line | class | technique / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `pow/2 V C2` -> `Q`; `mul/2 W Q` (`W` = parameter `a`); `neg/1 ...`; `call:exp/1 ...` | `Kgauss` | catalog row `e**(-a*t**2) (Re(a) > 0) -> sqrt(pi/a) e**(-w**2/(4*a))` (F:P01.C02), convention A | `PhfExact` | `Tabulated` |
| 2 | request `spectrum`: `Cont1D`, forward, convention A | — | region: guard `Re a > 0` (leaf guard), `strip_sigma = +inf` (entire), flags `Real`, `Even`, result real and even | — | `Symmetry` |
| 3 | request `energy` | — | `integral(exp(-2a t**2)) = sqrt(pi/(2a))`; Parseval counterpart `(1/(2*pi)) integral (pi/a) e**(-w**2/(2a)) dw` | `Structural` | `Parseval` |
| 4 | request `d_spectrum` | — | derivative GST differentiates the result expression in `a` (certificate 0, 10.1) | `Handoff` | `Quadrature` |

For `a = 2`, `w = 1.5`: `spectrum = sqrt(pi/2) e**(-2.25/8) =` **0.946051** (defining integral by Simpson `0.946051`, imaginary part `1.4e-16`: the result is real as the `Real`/`Even` flags predict). `energy =` **0.886227**; the Parseval side gives `0.886227` (both `0.8862269255`). `d_spectrum = F*(-1/(2a) + w**2/(4a**2)) =` **-0.103474** (central difference of the numeric transform `-0.103474`, difference `1.0e-11`). Convention `A`, type `Function`, space `L1` (also `L2`), exactness `Symbolic`. The class summary marks `spectrum` and `d_spectrum` as symbolic in `a`; the guard `a > 0` becomes `FT_REGION_GUARD` unless the `$param` range annotation proves it (strict mode would raise `E16065` at plan time otherwise).

## 17.2 Example B — composite recognition: a scaled, shifted, cosine-modulated Gaussian

`fourier(exp(-(2*t - 3)**2) * cos(5*t), t, w)`.

| id | flat line | class | note |
| :-: | :--- | :--- | :--- |
| 1 | `mul/2 C2 V` -> `L`; `sub/2 L C3` -> `L` | `L` | affine `2t - 3`, `alpha = 2`, `beta = -3` |
| 2 | `pow/2 L C2` -> `Q`; `call:exp/1 neg(Q)` | `Gq` | Gaussian with affine argument |
| 3 | `call:cos/1 mul(C5, V)` | `T` | modulation frequency `w0 = 5` (constant) |
| 4 | `mul/2 Gq T` | `Fmod` | **cosine-modulation fusion**, verified: `w0` constant, `T` of an affine argument |

Trail: `[Table: pass (composite), Linearity: pass (one term), Modulation: applied (rule 18), AffineArg: applied (rules 3 + 1), Table: hit e**(-a*t**2), a = 1]`. Derivation: `F{g}(w) = e**(-3*i*w/2) (sqrt(pi)/2) e**(-w**2/16)` (scale `1/abs(2)`, shift phase `e**(i*w*beta/alpha)`), then `F{g cos(5t)}(w) = (F{g}(w - 5) + F{g}(w + 5))/2`. At `w = 4` the closed form is **`0.031114156 + 0.412969382 i`**, the defining integral by Simpson on `[-6, 9]` gives `0.031114156 + 0.412969382 i` (agreement `4e-15`). Convention `A`, type `Function`, `Real` flag (Hermitian spectrum), `strip_sigma = +inf`, stamp `Quadrature` (design: 16 sample frequencies; the single frequency above was run) plus `Symmetry`. Three rule applications and one table probe replace a general-purpose integration.

## 17.3 Example C — equality marker, failing marker, and a distribution by the derivative route

**Equality marker.** `fourier(sin(t)/t * sin(t)/t, t, w)` yields `call:sin/1 V` -> `T`, `div/2 T V` -> `Fsinc`, `mul/2 Fsinc =`; the pattern `^mul/2 Fsinc =$` (no back-reference) selects the squared-window leaf `(sin(a*t)/t)**2 -> pi*a*tri(w/(2*a))` (`a = 1`) instead of a generic product rule; verify confirms hash-cons equality. At `w = 1`: `pi*(1 - 1/2) =` **1.570796**; defining integral (`2 * integral(0..3000)`, 6e5 panels) `1.5707963276` (truncation `8e-10`).

**Failing marker.** `fourier(sin(t)/t * sin(2*t)/t, t, w)` gives `mul/2 Fsinc Fsinc2`: the marker is **false** (`a = 1` versus `a = 2`), the squared-window leaf is not a candidate, no table key matches, and the ladder proceeds to rung 6: the product theorem with the **frequency-side convolution table** (rect*rect): `F{fg} = (1/(2*pi)) (pi rect(w/2)) * (pi rect(w/4)) = (pi/2) * overlap([-1, 1], [w - 2, w + 2])`; at `w = 1` the overlap is `[-1, 1]`, length 2, so the result is **3.141593 = pi**. The defining integral gives `3.141426` on `[0, 3000]`; the analytically known non-oscillatory tail of the integrand (`1/(4 t**2)`) adds `2 * 1/(4*3000) = 1.667e-4`, total `3.141593` (agreement `1.1e-8`).

**Distribution by the derivative route.** `fourier(1/(1 + exp(-t)), t, w)` (the sigmoid `s`, activation leaf, tag `tempered distribution via F{f'}`): `s` is not in `L1`, `s' = s(1 - s) in L1`. The derivative route (7.6) gives `F{s'}(w) = pi*w*csch(pi*w)` (table row; at `w = 0.7`: `0.4938431`, quadrature `0.4938431`), `F{s'}(0) = 1` (limits hand-off at the removable point), `s(-inf) = 0`, hence `F{s} = F{s'}/(i*w) + pi*delta(w) = pi*delta(w) - i*pi*csch(pi*w)`, which is the catalog row. Type `Distribution` (singular set `{0}`, order 0 for the `delta`, `P.V.` for `csch`), space `Tempered`. **Pairing stamp** with the odd test function `phi(w) = w e**(-w**2/2)` (a principal-value probe; the `delta` term drops because `phi(0) = 0`): `<F s, phi> = -i*pi * integral csch(pi*w) w e**(-w**2/2) dw = -1.2982378 i` and `<s, F phi> = -i*sqrt(2*pi) * integral s(t) t e**(-t**2/2) dt = -1.2982378 i` (difference `2e-14`).

## 17.4 Example D — `$eval` text: forward, convention conversion, inverse, two inversion routes

```vetra
$async $fn:"repl_fourier"(&FstAsyncService svc, u64 tc) -> Result[FstPlan, FstError] {
    $var: $handle[Result[FstPlan, FstError]] h <- svc.eval_plan("fourier(exp(-1.5*abs(t)), t, w)", FstWish::Both, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> plan -> verify, cached by canonical token hash
}
```

Tokens: `fourier IDENT`, `( OP`, `exp IDENT`, `( OP`, `- OP`, `1.5 NUMBER`, `* OP`, `abs IDENT`, `( OP`, `t IDENT`, `) OP`, `) OP`, `, OP`, `t IDENT`, `, OP`, `w IDENT`, `) OP`. The Pratt parser yields a `Cont1D` forward request on `exp(neg(mul(1.5, abs(t))))`; canonicalisation keeps `abs`; the flat line `call:exp/1 E` hits the table leaf `e**(-a*abs(t)) (Re(a) > 0) -> 2*a/(a**2 + w**2)` with `a = 1.5`: `3/(2.25 + w**2)`; at `w = 2` this is **0.48** (quadrature `0.48`). Convention `A`, `Function`, `L1`, `strip_sigma = 1.5` (poles at `w = +-1.5 i`: the analyticity strip is exactly the decay rate), flags `Real`, `Even`. **Conversion** to convention C (unitary) divides by `sqrt(2*pi)`: `0.48/sqrt(2*pi) =` **0.191492** (quadrature `0.191492`), recorded as `(leaf, A -> C)` in the trail.

**Inverse, text `ifourier(3/(2.25 + w**2), w, t)`.** The native inverse PHF has no key for the literal; the reverse index finds the mirror of the row above after the matcher binds `Ca = 3`, `Cb = 2.25` with the **relational guard** `Ca = 2*sqrt(Cb)` (verify step: `3 = 2 * 1.5`, a non-regular condition checked outside the regex). Result `e**(-1.5*abs(t))`. **Independent second route** (the stamp must not reuse the same entry): the native chapter row `1/(w**2 + a**2) -> e**(-a*abs(t))/(2*a)` with Linearity (`3 * ...`, `a = 1.5`) gives `3 e**(-1.5 abs(t))/3 = e**(-1.5 abs(t))`: equal, so the reverse-key uniqueness check (8.4) passes. **Contour route at `t = 1`** (rung 14): convention A, `cb*t = -1 < 0` closes upward; the residue engine returns the pole `w = 1.5 i`, order 1, residue of `F e**(i*w*t)`: `3 e**(-1.5)/(2*1.5 i)`; `f(1) = i * Res = e**(-1.5) =` **0.223130** (numeric inversion over `[-3000, 3000]`: `0.223130`, truncation `2e-8`). Stamp `RoundTrip` (forward of the result reproduces `3/(2.25 + w**2)`).

**Rational inverse by partial fractions.** `ifourier(1/((1 + i*w)*(3 + i*w)), w, t)`: rational in `s = i*w`, proper, both poles `s = -1, -3` in `Re s < 0` (causal): PF gives `(1/2)/(1 + i*w) - (1/2)/(3 + i*w)` and `f(t) = (e**(-t) - e**(-3*t))/2 * H(t)`; at `t = 1`: **0.159046** (numeric inversion `0.159046`, difference `1.4e-8`). Cover-up check: `A_1 = P(s_1)/Q'(s_1) = 1/((s_1 + 3)) = 1/2`.

## 17.5 Example E — discrete requests: algorithm selection, exactness and the Gauss-sum oracle

| request | plan | model cost (real flops, *target*) |
| :--- | :--- | :--- |
| `fft` of `[1, 2, 3, 4]`, integer input, `exact` | `N` divides 4: `ExactRing` over the Gaussian integers (Codelet); result `[10, -2+2i, -2, -2-2i]` **bit-exact**; Parseval `sum abs(x)**2 = 30 = 120/4` in integers; real input: conjugate symmetry `X[3] = conj(X[1])`, 3 stored bins | straight-line, 0 multiplications |
| `fft`, `N = 1024` complex | `SplitRadix` (Stockham when out-of-place) | `4*1024*10 - 6*1024 + 8 = 34 824` (radix-2: `51 200`) |
| `fft`, `N = 17` | `Rader` (`p - 1 = 16` smooth) | `496` versus `Direct` `2 278` and `Bluestein` (`M = 64`) `4 068` |
| `fft`, `N = 997` | `Bluestein`, `M = 2048` (`p - 1 = 996 = 4*3*83`, `83 > p_direct`) | `257 748` versus `Direct` `7 950 078` |
| `fft`, `N = 1000 = 8 * 125` | `GoodThomas` (coprime factors, no twiddles) | by DP over divisors |
| `sum_(n=0..6) exp(2*pi*i*n**2/7)` (oracle) | quadratic Gauss sum, `N = 7 = 3 (mod 4)`: `i*sqrt(7)` | exactness check of the float plan |

*Checked*: `N = 4` exact transform as stated; Rader (`N = 5`, `g = 2`) equals the direct DFT (maximum difference `0.0` in double precision); Bluestein (`N = 7`, complex random input, `M = 16`) equals the direct DFT to `3.7e-15`; the Gauss sum for `N = 7` is `1.5e-15 + 2.6457513 i` against `i*sqrt(7) = 2.6457513 i`; the split-radix/direct/Rader/Bluestein costs follow from the stated formulas. A float FFT on integer input is bit-exact for `N = 4` and **not** for `N = 8` (twiddle `sqrt(2)/2`): the planner selects `ExactRing` (rank 4 over `Z[zeta_8]`) when exactness is requested for `N = 8`.

## 17.6 Example F — sampling, aliasing and window choice with real numbers

`fft` of samples of `exp(-2*t**2)` with `eps = 1e-10` (7.9): `Omega_eps = sqrt(4*2*ln(1e10)) =` **13.5723**, `T <= pi/Omega_eps =` **0.231471**; `t_eps = sqrt(ln(1e10)/2) = 3.39307`, `L = 6.78614`, `N >= L/T = 29.32`: plan `N = 30` (Good-Thomas `2*3*5`) or `32` (split-radix, `4*32*5 - 192 + 8 = 456`). *Checked*: `dt * DFT` with `N = 30` reproduces `sqrt(pi/2) e**(-w_k**2/8)` for `abs(k) <= 8` to `2.5e-11`, with `N = 32` to `2.3e-11` (both at the `eps` floor, as predicted). The plan's `err_bound` is the aliasing + truncation estimate `1.0e-10 * F(0) = 1.25e-10` (`F(0) = sqrt(pi/2) = 1.2533`) (`err_is_rigorous = 0`: the tails are closed forms but the bound is the amplitude criterion, not a proved integral). **Window choice** for a leakage requirement `-40 dB`: Hamming (sidelobe `-42.5 dB`, `ENBW = 1.363`) beats Hann (`-31.5 dB`) and Blackman (`ENBW 1.727`); direct sums for `N = 64` give `ENBW(Hamming) = 1.3628`, `ENBW(Hann) = 1.5000`, scalloping `-1.4236 dB` for Hann and `-3.9215 dB` for the rectangular window. **Poisson cross-check** (series engine supplies the sum): `sum_n e**(-abs(n)) = coth(1/2) = 2.163953` (direct sum `2.163953`), the theta identity at `t = 0.7` `1.2221051 = 1.2221051`. **COLA**: periodic Hann with hop `N/2` sums to `1` (`[1, 1, 1, 1]`).

## 17.7 Example G — inversion at a jump: Dirichlet midpoint, Gibbs overshoot and the Fejer window

`ifourier(2*sin(w)/w, w, t)` (spectrum of the unit box): table inverse (the mirror of `rect`) gives `f(t) = 1` for `abs(t) < 1`, `0` for `abs(t) > 1`, and by the Dirichlet policy the **midpoint `1/2`** at `abs(t) = 1` (`Midpoint` flag, `L2`, not `L1`: `F = O(1/abs(w))` so the inversion integral converges only conditionally, 7.7). A **band-limited numeric** inversion with cut-off `W = 40` overshoots: `(1/pi) Si(pi) - 1/2 = 0.0894899` of the jump (`Si(pi) = 1.8519371`); *checked*: at `t = 1 - pi/W` the truncated value is `1.08898`, maximum over the scan `1.08904`; with `suppress_gibbs = 1` the Fejer weights give maximum **0.97508** (never above 1) and `0.4961` at `t = 1` (truncation `0.5005`): the plan reports the smoothing it applied. Stamp `Quadrature` for the numeric plan, `RoundTrip` for the closed form (the forward row of `rect` reproduces `2*sin(w)/w`).

## 17.8 Example H — adjoint rules and an n-D separable transform

**Adjoint of a spectral layer.** `y = ifft(M * fft(x))` with complex `M`, `N = 8`: the plan emits `x_bar = ifft(conj(M) * fft(y_bar))` and `M_bar_k = fft(y_bar)_k * conj(X_k)/N`. *Checked*: `<y_bar, y> = -0.6150209991`, `<x_bar, x> = -0.6150209991`, `<M_bar, M> = -0.6150209991` (all three equal to `1e-15`). The DFT adjoint (rule 2 of 10.1, `Backward`: `N * IDFT`) agrees with the definition to `9.1e-15` (`N = 12`, random complex); `rfft` adjoint (zero-padded half spectrum, rule 4) `-5.783445273` both sides; `irfft` adjoint (rule 5, weights `1, 2, 2, 2, 1`) `2.040554385` both sides. The continuous rule: `F_A^* = 2*pi*F_A^(-1)`, verified on `f = e**(-t**2/2)`, `g = e**(-w**2)`: `<F f, g> = <f, F^* g> = 2*pi/sqrt(3) = 3.6275987`.

**n-D.** `fourier(exp(-(x**2 + 2*y**2)), (x, y), (k1, k2))`: factorised over disjoint variables (`x` and `y`), each factor a Gaussian row with `a = 1` and `a = 2`; separable product `pi/sqrt(2) * e**(-(k1**2/4 + k2**2/8))`; at `(1, 2)`: **1.0493346** (product of the two 1-D quadratures `1.0493346`). The matrix form `pi**(n/2) det(M)**(-1/2) e**(-k^T M**(-1) k/4)` with `M = diag(1, 2)` gives the same value. Axis-wise plans: `x` axis `N = 1000` (`GoodThomas`), `y` axis `N = 1024` (`SplitRadix`).

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16067` (region cap) |
| Stage B match | `O(region)` PHF probes (forward and reverse) + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16061`, `FstMatchError` |
| Stage C region | `O(region)` interval arithmetic + `O(s)` peer limit queries | region arrays | per request | `E16062`, `E16065` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)`; property chain `O(wrapper depth)` | memo DAG | tasks per request, speculative races | `E16061`, `E16067`, `E16068` |
| Convention conversion | `O(result size)` symbolic substitution | none | memoised, pure | `E16064` |
| DFT planning | `O(sum over divisors)` cost DP, cached | plan + twiddle tables | single-flight per `(N, kind, norm)` | `E16067` |
| FFT execution | model of 7.8 (`4 N log2 N - 6 N + 8` for powers of two) | `O(N)` (+ `O(M)` for Bluestein) | batch/independent sub-transform parallel | — |
| Stage E verify | `O(n_points)` peer evaluations, or one opposite-direction plan | stamp record | per result | `E16063` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16066` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `fourier_transform` / `inverse_fourier_transform` | Mathematica `FourierTransform` | NumPy/SciPy FFT | FFTW | **Vetra FST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Conventions | fixed unitary ordinary-frequency default | `FourierParameters {a, b}` | `norm` modes for the DFT | un-normalised | **registry A-E + DFT norms with exact conversion incl. delta weights (7.2)** |
| Distribution-valued results | partial (delta in some pairs) | generalised functions | n/a | n/a | **typed `Function`/`Distribution`/`Series`; legality table; pairing stamp (7.6, 8.4)** |
| Properties / composites | rule-based, limited | extensive | n/a | n/a | **rewrite system with termination proof, composite recognition, space conditions (7.3-7.7)** |
| Inverse | separate function | separate function | `ifft` | backward plan | **same engine, reverse key, stamped by the opposite direction (6.9, 8.4)** |
| Algorithm selection | n/a | internal | pocketfft internal | planner flags + wisdom (Rader, Bluestein included) | **cost-model planning, deterministic, exactness classes (7.8)** |
| Exact integer DFT / convolution | no | exact for small symbolic inputs | no (float) | no | **`ExactRing`, `ExactConv` (NTT + CRT bound)** |
| Aliasing / leakage statement | none | none | none | none | **explicit sampling condition, error bound, window table (7.9-7.10)** |
| Adjoint / gradient | n/a | n/a | framework-dependent | n/a | **exact adjoint rules (10.1)** |
| Compile-time planning / caching | none | none | none | plan reuse at run time | **phase 5.12, query-cached, EBR plans** |
| Peer engines | internal | internal | none | none | **typed async hand-offs (10)** |

This table characterises typical documented behaviour of other systems for orientation only; it is not a benchmark and the FST is a design.

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion (the node still reaches rungs 1-2 by hash).
2. **Non-regular constraints** (constant affine coefficient, unit-modulus exponent, equal window widths, relational parameter guards such as `Ca = 2*sqrt(Cb)`, aliasing inequality) are checked in *verify*, not encoded as back-references.
3. **A convention is never implicit**: every result is stamped with its `TecConvention`; unlabelled rows are `E16064`, never assumed.
4. **Delta weights survive conversion**: `delta(c*w) = delta(w)/abs(c)` is part of every `w -> c*w'` substitution; a conversion that loses it fails the pairing stamp.
5. **Function versus distribution is a type, not a comment**: `F{1}(0)` is never evaluated pointwise; singular sets are reported.
6. **Products of singular distributions at one point are undefined** (`E16062`), not regularised by guess.
7. **Growing exponentials have no Fourier transform in `S'`**: the Laplace engine is suggested, never a formal integral.
8. **Duality is applied at most once** and only onto a table hit (termination, 7.3).
9. **Jump values are Dirichlet midpoints**; a truncated inversion reports Gibbs overshoot `0.0894899 * Delta` unless Fejer weights are requested.
10. **Sampling states its aliasing bound**; non-band-limited signals never get a "zero error" claim.
11. **Exactness is a class**: float FFTs of integer data are bit-exact only for `N in {1, 2, 4}`; `ExactRing`/`ExactConv` otherwise; the plan says which one it is.
12. **Ill-posed inverses are regularised and labelled**, never closed-formed by guess; the regulariser and residual travel with the result.
13. **Catalog defects are repaired, not matched**: pipe-truncated mirror rows (5.4) are regenerated from the forward row.
14. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
15. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog round trip** | for every pair row with concrete constants, `F**(-1){F f}` returns `f` a.e. (and distributions pair equal) through a *different* rule set; failures block the tree build |
| **Mirror integrity** | every `MIR` leaf equals its forward row with sides swapped; the 60 truncated ones are listed and regenerated; reverse-key collisions (50 in the forward subtree) give equal converted results |
| **Convention algebra** | `A -> B -> C -> D -> A` is the identity on text and on numeric values; delta/PV/sign/Heaviside/comb atoms pass test-function pairing in every pair of conventions; the closed constants of 7.2 reproduce the 15 catalog conversion rules |
| **Property engine** | each wrapper rule vs the defining integral on random catalog signals; termination on adversarial wrapper stacks (deep affine, 16 nested modulations, repeated duality) within `ladder_budget`; duality never applied twice on a path |
| **Space and type** | `L1`/`L2`/`S'`/regularised propagation table against known pairs; undefined products and non-tempered growth return `E16062` and never a value |
| **Distribution pairing** | Gaussian, Hermite-Gauss and odd test functions for every `delta`/`P.V.`/comb/homogeneous row (396 + 358 marked leaves) |
| **Discrete** | direct DFT vs every algorithm for `N = 1..200` and a set of larger primes/composites; Rader/Bluestein/Good-Thomas/real-pack agreement `<= c*eps*sqrt(log N)`; `ExactRing` bit-exact vs Gaussian integers; `ExactConv` vs big-integer multiplication; quadratic Gauss sums for `N = 1..64` |
| **Sampling and windows** | aliasing bound vs measured error for Gaussian, Lorentzian, sech signals; window table constants (`ENBW`, scalloping) vs direct sums; COLA/WOLA for the standard windows and hops |
| **Inverse** | rational spectra by PF vs residue route agree; delay switch at `t = T`; real-axis poles give PV + half residues; Gibbs overshoot `0.0894899`; Fejer never exceeds 1 for non-negative targets |
| **Adjoint** | `<A x, y> = <x, A^* y>` for every operator of 10.1 (complex and real-input variants), finite-difference gradient check of spectral layers, STFT COLA adjoint, continuous Gaussian adjoint `2*pi/sqrt(3)` |
| **n-D** | separable and quadratic-form Gaussians vs product of 1-D results; radial reduction vs Hankel peer; axis-wise plans vs full n-D direct DFT on small arrays |
| **Hand-offs** | each peer request/reply round trip is deterministic; a missed deadline skips an optional rung and raises `E16068` for a mandatory one; a peer SHA change invalidates exactly the dependent plans; cycle guard depth 2 with the IST |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly; truncated catalog cells rejected by the generator |
| **Async ordering / determinism** | results independent of task completion order; speculative rung races resolve by the fixed rule of 12.6; FFT plans bit-reproducible across lane counts |
| **Incrementality** | editing one function invalidates only its FST/summary/plan/code (and callers on signature change); a rule patch invalidates only dependents; a default-convention change invalidates all convention-keyed plans |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Backprop engine (adjoint consumer): [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)
- Rule catalogs and containers: [`fourier-transforms.md`](./fourier-transforms.md), [`fourier-tree-container.md`](./fourier-tree-container.md), [`inv-fourier-transforms.md`](../inv-fourier/inv-fourier-transforms.md), [`inv-fourier-tree-container.md`](../inv-fourier/inv-fourier-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`gradient-tree-container.md`](../../calculus/grad/gradient-tree-container.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)
- Peer catalogs: [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md), [`limits.md`](../../calculus/limits/limits.md), [`series.md`](../../math/series/series.md), [`sequences.md`](../../math/sequences/sequences.md), [`residues.md`](../../calculus/residues/residues.md), [`functional-approx.md`](../../math/functional-approx/functional-approx.md), [`laplace-transforms.md`](../laplacian/laplace-transforms.md), [`z-transforms.md`](../z-tranform/z-transforms.md), [`mellin-transforms.md`](../mellin-transform/mellin-transforms.md), [`hankel-transforms.md`](../hankel-transform/hankel-transforms.md)
- Peer shadow-tree engines and their compile phases / opcode blocks (all **PENDING CONVENTION**): derivative GST 5.5 (`0x70..0x7F`), integral 5.6 (`0x80..0x8F`), limits 5.7 (`0x90..0x9F`), series 5.8 (`0xA0..0xAF`), residues 5.9 (`0xB0..0xBF`), partial fractions 5.10 (`0xC0..0xCF`), sequences 5.11 (`0xD0..0xDF`), **Fourier + inverse 5.12 (`0xE0..0xEF`, this document)**, Laplace + inverse 5.13 (`0xF0..0xFF`), Z + inverse 5.14 (`0x0100..0x010F`), Mellin 5.15 (`0x0110..0x011F`), Hankel 5.16 (`0x0120..0x012F`), functional approximation 5.17 (`0x0130..0x013F`): [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`z-shadow-tree-engine.md`](../z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md), [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)

## 18.6 Open items

1. **Request spellings** (`fourier`, `ifourier`, `$ft`), the `FstConfig.convention` field and the attribute `@ft_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16061..E16068`, the **opcode block** `0xE0..0xEF` and the **phase number** 5.12 have no registry entry.
3. **Permanent id map** (`fourier-id-map.md`, `fourier-regex*.csv` and `inv-` counterparts) and the proposed banks `0x0010`/`0x0011` are specified (6.8) but not generated.
4. **Chapter-level routes** (5.4) and the heuristic `dist`/rule sub-classes are textual; the counts will move when the generator learns more idioms.
5. **Catalog defects found while computing** (not repaired here, since the catalogs and containers are not modified by this specification): (a) 60 of the 507 `I:P03.C01` leaves are pipe-truncated; (b) the forward container's section 3 states "53 rules + 531 rows" while its section 16.3 gives 163 rules + 1350 rows; (c) 33 forward and 61 inverse duplicate-key groups (some intentional: convention variants) are not marked as such; (d) the forward catalog restates in `F:P06.C02` pairs it calls "corrected" although the main-table rows `1/(a + i*t)`, `1/(a - i*t)` already agree with them (no numeric conflict found).
6. **Non-abelian group Fourier analysis, fractional/linear-canonical closed forms beyond the catalog rows**: recognised and bound only.
7. **Distribution product legality** uses a conservative disjoint-singular-support rule; a wave-front-set criterion could admit more products (scope decision).
8. **`ExactRing` is limited to `N <= 64`**; an exact modular (NTT) route for the DFT proper (not only for convolutions) needs a choice of ring homomorphism and is not specified.
9. **TEC contract with the sibling engines** (3.2, 10.0): reconciled against the final text of the four sibling documents (rows rewritten, extension records and the id-bank table added in 3.2). Remaining: the registry entries for the extension records, the per-engine `TecSpace` range convention and the banks are **PENDING CONVENTION**; four engine texts (integral, partial fractions, sequences, functional approximation) still state `bank = 0x0000`.
10. **FST-specific wire types** `FstGridRequest`, `FstRegularRequest` (10.7) are proposals; the functional-approximation engine may define different ones.
11. **Cost constants** (flop weights, `p_direct`, `four_step_min`, `exact_n_max`, budgets) are design targets to be tuned by the benchmark plan; offline measured tuning is not defined.
12. **Cotangent convention** for complex outputs (`X_bar = dL/dRe + i dL/dIm`) is stated here once and must match the derivative GST's complex-gradient convention.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Forward catalog source | `fourier-transforms.md`, 1871 lines, SHA-256 `a233d5867e2cb6d384255b4c168c51e1f54c0fd4285ba1f5f526d4bdf73432d0` (identical to the container's coverage proof) |
| Inverse catalog source | `inv-fourier-transforms.md`, 1246 lines, SHA-256 `ffa46861b30483ddacdcee722929c47d0dd655ebf843a08cb7eec741e4613765` (identical to the container's coverage proof) |
| Container files (for the automaton key) | `fourier-tree-container.md` SHA-256 `3074a2bfeb9fc7b3b646648527f588f046d81cde8f0733fe25390057e49ea01f`; `inv-fourier-tree-container.md` SHA-256 `c54542c80e766316566c374edba385830a7d4dd34cfcd7a351b1ade78d921b4d` |
| Catalog leaves | forward 1513 (1350 rows + 163 rules), 53 chapters, 6 parts; inverse 1109 (995 rows + 114 rules), 23 chapters, 6 parts; **2622 leaves, 76 chapters** |
| Route totals (section 5.4) | forward `TBL` 436, `NAM` 318, `DSC` 216, `PRP` 163, `APP` 106, `DST` 67, `PDE` 52, `WIN` 38, `TFA` 37, `SMP` 31, `GRP` 28, `SPD` 21; inverse `MIR` 507, `TBL` 250, `ILL` 113, `PRP` 92, `DST` 34, `DSC` 31, `TFA` 29, `NUM` 27, `CTR` 22, `NAM` 4 |
| Rule leaves (sub-classes, heuristic) | 277: rewrite 38 + 21, conversion 15 + 0, theorem-like 59 + 13, other 51 + 80 |
| Distribution-marked leaves (heuristic) | forward 396, inverse 358 |
| Activation tags (forward `NAM`, 318) | derivative route 163, piecewise tempered 39, quadrature spectrum 39, named tempered 24, k-space FFT 17, Dirac sum 12, Hermite/Bessel 7, fractional symbol 6, Wirtinger 3, literal 8 |
| Mirror (`I:P03.C01`, 507) | 447 verbatim role-swapped forward rows (302 from the four activation chapters); 60 pipe-truncated |
| Key collisions | forward: 1477 distinct keys, 33 shared (36 extra leaves); inverse: 1021 distinct, 61 shared (88 extra); forward reverse keys over 1350 rows: 1294 distinct, 50 colliding |
| `RegexSet` capacity check | 2345 flat-matchable pair rows vs `max_set_patterns` 4096 -> 1 shard; 277 rule leaves structural; 322 `named` leaves use `name-*` patterns only |
| Permanent-id plan | forward 53 blocks `0x00..0x34`; inverse 24 blocks `0x00..0x17` (I:P03.C01 takes two); banks `0x0010` / `0x0011` proposed |
| Parser | `regen.parse` helper (read-only import) for both catalogs; classification, collision and mirror scripts in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3, no third-party libraries; results quoted in sections 7, 10 and 17 |

The route classification and the `dist` markers are **heuristic text classifications**, not semantic proofs; they exist to make the automatic-versus-bound split explicit and reproducible. Regenerate this record whenever either catalog changes (the SHA-256 values are embedded above).
