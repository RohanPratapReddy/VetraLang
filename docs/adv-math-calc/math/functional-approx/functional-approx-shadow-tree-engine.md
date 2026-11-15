# FUNCTIONAL-APPROXIMATION SHADOW TREE (`FAST`) — AST-ALIGNED APPROXIMATION-REQUEST TRAVERSAL, FEATURE-DRIVEN METHOD SELECTION, ERROR-CONTROLLED CERTIFIED APPROXIMANTS & ASYNC CACHED PLAN COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Functional-Approximation Shadow Tree (FAST)**. It is the numerical back-end analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST") and of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST"), and is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`FaNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment and statement inside every function and class** in which a function, derivative, integral, transform or inverse transform must be **approximated** (no closed form exists, or the caller asked for a numeric method), **extracts the features** of the function being approximated (analytic strip, singularity type, smoothness, dimension, oscillation, decay, noise, sample layout), **matches** them against the **Functional-Approximation Tree** rule catalog ([`functional-approx-tree-container.md`](./functional-approx-tree-container.md), which indexes all 2780 entries of [`functional-approx.md`](./functional-approx.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **selects** a method by a feature-to-method ladder with a stated error law, **builds and certifies** the approximant or value, and produces **approximation plans** whose every result carries an **error bound with an explicit kind (rigorous / estimated / probabilistic)**, a **validity domain** and a **diagnostics record**.
- **NOTE**: Unlike the GST and the IST (which are *requested by user code*), the FAST is mostly **requested by the other engines**: the integral, limits, series, residues, partial-fractions, sequences and the transform engines all send one **typed request / typed reply** (section 10.1, `FaRequest` / `FaReply`) when no closed form exists. It is a **service engine**; its own AST traversal covers the user-level constructs (`approximate`, `fit`, `interp`, `ilt`, `regularize`, `quad` with method options, `@approximate` surrogates) and the numeric-fallback sites that peer engines mark.
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing `functional-approx.md` with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) and in the stated error laws of section 7 were checked in pure Python (tanh-sinh, trapezoid, exact-rational Pade solves, fixed Talbot, Gaver-Stehfest, Cholesky Tikhonov, Halton QMC, Gaussian-process quadrature); nothing in this specification was compiled or run.
- **NOTE**: The *matching classes* of section 5.4 (`table`, `law`, `recipe`, `warn`) are a **heuristic text classification** of catalog entries, not a semantic proof (same status as the `class` column of the GST). Soundness never rests on them: every reported bound has a **kind** and, when it is `Rigorous`, a named **proof** (section 8.1).

---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A program (or another shadow-tree engine acting for it) needs a number or an object that has **no closed form**: the value of an integral with an endpoint singularity, the derivative of a black-box simulation, an inverse Laplace transform known only through `F(s)`, a smooth surrogate of scattered measurements, a deconvolution of noisy data, a transform of a billion-term kernel sum. The classical answer is "call a general-purpose numerical routine", which leaves four defects: the **method is chosen once and for all** (so a double-exponential rule is never used where it would converge exponentially and a Gauss rule is used where it stalls); the **error is a hope** (a number is returned with no statement of how it was obtained or whether it can be trusted); the **same approximant is rebuilt at every call**; and **ill-posed problems silently amplify noise**.

A **compile-time shadow tree** does the method selection and the (expensive) construction *once per function*, caches the verified approximant, and lets every later call execute a precomputed plan. The defining difference from the GST and the IST: **there is no "correct answer by rule"; there is only an answer with an error law, and the error law is true only under hypotheses on the function.** The FAST therefore plans *hypothesis checks* (is the function analytic in a strip of this width? is the singularity at the endpoint? is the noise level known?) and **never lets an estimated bound pass as rigorous** (the *soundness rule*, section 8.1).

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never report an estimated bound as rigorous** | every bound carries `FaBoundKind`; `Rigorous` requires a named `FaProof` whose hypotheses the engine verified; composition takes the *weakest* kind; callers may demote, never promote (8.1, 8.2) |
| 2 | **Right method for the function** | feature extraction (analytic strip, singularity, smoothness, dimension, oscillation, decay, noise, layout) -> decision table with stated error law and a cost to reach the tolerance computed by inverting the law (7.2, 7.3) |
| 3 | **Error-controlled** | every rung has an a-posteriori estimate; the certification ladder (residual, hold-out, two-method comparison, interval bound) decides what is published (8.3) |
| 4 | **Honest about ill-posedness and noise** | noisy data go through regularised inversion with a stated parameter rule (discrepancy, L-curve, GCV); rules that are known to fail are guarded (7.9) |
| 5 | **Cached** | one approximant per (function hash, domain, accuracy class); invalidation by function edit, catalog SHA, precision and seed (9.3) |
| 6 | **Differentiable** | the derivative of an approximant is a plan (differentiation matrix, derivative of the expansion), coordinated with the derivative GST; the derivative's error bound is *not* inherited from the function's (10.2) |
| 7 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, speculative method races, `$handle` data-flow to peer engines (10, 12) |
| 8 | **Exhaustive** | every approximation-requesting construct class in 5.1 is handled; every one of the 24 parts / 120 chapters is bound in 5.4 |
| 9 | **Safe and deterministic** | untrusted `$eval` text through the linear-time regex engine only; typed errors `E16111..E16118`; budgets on every refinement loop; deterministic seeds (12.6) |

## 1.3 Where the FAST sits

New compile phase **5.17 "Functional-Approximation Shadow"** (**PENDING CONVENTION**: phase number proposed; the allocation table below gives every engine a distinct phase and opcode block) between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** and runs again after monomorphization for generic functions (one FAST per instantiation, like VIR). It **needs** the derivative GST (differentiation of approximants, verification by derivative, 10.2) and **is needed by** every other engine for its numeric fallback; because it is a leaf service (it never asks a peer to approximate *the same request again*), the dependency graph has no cycle (10.10 cycle guard).

| Engine | Phase | Opcode block (u16, all PENDING CONVENTION) |
| :--- | :-: | :--- |
| Derivative GST | 5.5 | `0x70..0x7F` |
| Integral IST | 5.6 | `0x80..0x8F` |
| Limits | 5.7 | `0x90..0x9F` |
| Series | 5.8 | `0xA0..0xAF` |
| Residues | 5.9 | `0xB0..0xBF` |
| Partial fractions | 5.10 | `0xC0..0xCF` |
| Sequences | 5.11 | `0xD0..0xDF` |
| Fourier (+ inverse) | 5.12 | `0xE0..0xEF` |
| Laplace (+ inverse) | 5.13 | `0xF0..0xFF` |
| Z (+ inverse) | 5.14 | `0x0100..0x010F` |
| Mellin | 5.15 | `0x0110..0x011F` |
| Hankel | 5.16 | `0x0120..0x012F` |
| **Functional approximation (this spec)** | **5.17** | **`0x0130..0x013F`** |

| # | Phase (compilation-engine section 1.4) | FAST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types, constants, parameter ranges, sample-array shapes and dtypes |
| 5 | Borrow / lifetime checking | ownership facts (a sample buffer is not mutated while an approximant built from it is live) |
| 5.5-5.16 | Peer shadow engines | send `FaRequest`s; receive `FaReply`s (section 10) |
| **5.17** | **Functional-Approximation Shadow (this spec)** | **build FAST, extract features, select, construct, certify, cache** |
| 6 | Decorator/macro expansion, monomorphization | re-key FAST per instantiation |
| 7 | VIR construction | consumes the plan: emits `fa.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on emitted approximant evaluators |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `FA_*` ops and evaluator kernels (12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    PEER["Peer engines<br/>deriv / integral / limits / series /<br/>residue / PF / sequences / transforms"]
    FAST["FAST<br/>(SoA, same ids)"]
    FT["Functional-Approx Tree<br/>(method catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(feature fusion + text)"]
    SEL["Feature probe +<br/>selection ladder"]
    CERT["Certification ladder"]
    CACHE["Approximant cache"]
    PLAN["FaPlan<br/>(approximant / value + bound kind + diagnostics)"]
    VIR["VIR fa.* / Tier-1..3 JIT"]

    SRC --> AST --> FAST
    PEER -->|FaRequest| FAST
    FT <--> FAST
    RX <--> FAST
    FAST --> SEL --> CERT --> PLAN
    SEL <--> CACHE
    PLAN -->|FaReply| PEER
    PLAN --> VIR
```

## 1.4 What "FAST" adds on top of existing pieces

| Existing piece | What it already provides | What the FAST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel approximation-oriented annotation tree (request target, representation, features) |
| Functional-Approx Tree (`functional-approx-tree-container.md`) | method lookup by head/shape, formulas, error or convergence statements and conditions as text (its sections 6-12) | the **traversal that asks the right question**, **feature extraction**, the **selection ladder** with executable error laws, the **certification ladder**, caching, the **single typed request/reply** all peers use |
| IST numeric ladder N0-N7, RST rational-approximation call, SST Pade/Chebyshev call, PST pole-residue call | each peer decides the *target* and the *tolerance* | one engine owns the *choice among concrete methods* and the *error bound semantics* for all of them (10.1 gives the adapters for the older per-peer structs) |
| Derivative GST | exact symbolic derivative plans | derivative of an *approximant* (differentiation matrices, derivative of the expansion) with a separately stated, usually weaker, error law (10.2) |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **feature/request pattern automaton** and the `$eval` request lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **FAST** | Functional-Approximation Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *approximation-region* node |
| **Request** | A node (or a peer message) asking for an approximation: target (value, derivative, integral, transform, inverse, fit, poles/residues, extrapolation, operator apply), representation of the function, domain, accuracy, budget (section 3, 10.1) |
| **Representation** | How the function is available: AST node, samples, black box, kernel, coefficients, moments, transform data, matrix-free operator |
| **Approximation region** | The sub-DAG below a request that defines the function to approximate; only region nodes get a `FastNodeHot` record |
| **Features** (`FaFeatures`) | The measured or declared properties that drive method choice: analytic strip width `d`, singularity kind and location, smoothness class, dimension, oscillation `omega`, decay at infinity, noise level, sample layout (7.2) |
| **Probe** | A budgeted, deterministic sequence of evaluations (or inspections of samples/AST) that estimates the features and the constants of an error law |
| **Error law** | The stated convergence statement of a catalog method (`C rho**(-N)`, `C N**(-p)`, `exp(-c sqrt N)`, `exp(-c N / ln N)`, `N**(-1/2)`, ...), with its hypotheses; inverted to give the cost of reaching a tolerance (7.3) |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `V/C/E/P/B/...`) |
| **Flat line** | ASCII line describing one node (or one request) for the regex matcher (6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `exp(-x) * g(x)` as a Gauss-Laguerre weight, a power series plus Wynn's epsilon as a Pade fusion) as one catalog leaf or rule instance |
| **Selection ladder** | Cost-ordered list of method rungs gated by features (7.1) |
| **Bound kind** (`FaBoundKind`) | `None`, `Estimated`, `Probabilistic`, `Rigorous` (8.1) |
| **Proof** (`FaProof`) | The named reason a bound is rigorous: `Interval`, `Stieltjes`, `AlternatingTail`, `CauchyEstimate`, `ChebTail`, `LipschitzGrid`, `MonotoneBracket`, `BernsteinEllipse` (8.1) |
| **Approximant** | The constructed object (barycentric rational, sinc/DE expansion, RBF expansion, spline, wavelet coefficient set, exponential sum, regularised solution, ...) with its evaluator, validity domain and error record |
| **Plan (`FaPlan`)** | Execution-ready description: approximant evaluator or value program, bound, validity domain, diagnostics, cache key |
| **Stamp (`FaStamp`)** | Certification evidence: `Proven`, `Compared`, `HeldOut`, `Residual`, `Tabulated`, `Unverified` (8.4) |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `FAST` annotation arrays, (2) `FunctionFaSummary`, (3) one `FaPlan` per request, (4) emitted code (VIR / bytecode / evaluator kernels) cached by content hash, (5) approximant cache entries (9.3).

---

# 3. DATA MODEL

```vetra
$enum: FaTarget : u8 {
    None = 0, Value = 1, Derivative = 2, Integral = 3, Transform = 4, Inverse = 5,
    Fit = 6,              # construct an approximant of the function itself (interpolation / regression / surrogate)
    PolesResidues = 7,    # numerical pole/residue (or exponential-sum) model of the function
    Extrapolate = 8,      # limit / sum / continuation by rational or exponential-sum extrapolation
    OperatorApply = 9,    # fast apply of a kernel operator (fast summation, H-matrix, NUFFT)
    Sample = 10           # choose sample points (nodes, QMC points, sensors) with a stated quality measure
}

$enum: FaTransformKind : u8 { None = 0, Laplace = 1, Fourier = 2, Mellin = 3, Hankel = 4, Z = 5, Radon = 6, Abel = 7, Hilbert = 8, Kernel = 9 }

$enum: FaReprKind : u8 {
    Ast = 0,              # symbolic: an AST node, evaluable and (often) differentiable by the GST
    Samples = 1,          # (x_i, f_i) data, possibly noisy
    BlackBox = 2,         # opaque evaluable callee (a plan handle): evaluations cost something, derivatives only by approximation
    Kernel = 3,           # k(x, y) with a known family (RBF row, Green function) or a callable
    Coefficients = 4,     # power-series / expansion coefficients c_k (Pade, Wynn, Borel inputs)
    Moments = 5,          # Hankel moment sequence (Stieltjes, Gauss quadrature from moments)
    TransformData = 6,    # F(s) as a callable on the complex plane, or measured F on a line / real axis
    MatrixFree = 7        # operator given by its action v -> A v (inverse problems, H-matrices)
}

$enum: FaLayout : u8 { None = 0, Equispaced = 1, ChebyshevFirst = 2, ChebyshevSecond = 3, TensorGrid = 4, Scattered = 5, Adaptive = 6, LatticeOrNet = 7, SparseGrid = 8, StreamOnline = 9 }

$enum: FaSingKind : u8 {
    None = 0, Pole = 1, BranchPoint = 2, EndpointAlgebraic = 3, EndpointLog = 4, InteriorKink = 5, Jump = 6,
    Essential = 7, NearReal = 8,          # a singularity close to the real domain (small strip width)
    Fractal = 9, Unknown = 255
}

$enum: FaSmooth : u8 { Analytic = 0, EntireOrSuperExp = 1, Cinf = 2, Ck = 3, Sobolev = 4, Holder = 5, BoundedVariation = 6, Discontinuous = 7, Unknown = 255 }
$enum: FaDecay : u8 { Compact = 0, Exponential = 1, Algebraic = 2, Oscillating = 3, None = 4, Unknown = 255 }
$enum: FaAccuracy : u8 { Absolute = 0, Relative = 1, Mixed = 2, Digits = 3 }
$enum: FaNorm : u8 { Linf = 0, L2 = 1, L1 = 2, Energy = 3, Sobolev = 4, Pointwise = 5 }
$enum: FaRigorWish : u8 { EstimatedOk = 0, RigorousRequired = 1, ProbabilisticOk = 2 }      # what the caller accepts; never upgraded by the engine
$enum: FaBoundKind : u8 { None = 0, Estimated = 1, Probabilistic = 2, Rigorous = 3 }         # ordered by trust; composition takes the minimum (8.2)
$enum: FaProof : u8 { None = 0, Interval = 1, Stieltjes = 2, AlternatingTail = 3, CauchyEstimate = 4, ChebTail = 5, LipschitzGrid = 6, MonotoneBracket = 7, BernsteinEllipse = 8 }
$enum: FaRung : u8 {                                   # selection-ladder rungs, section 7.1
    Cache = 0, Table = 1, Structural = 2, StripAnalytic = 3, Rational = 4, Smooth = 5, Kernel = 6, Multiscale = 7,
    Sampling = 8, Regularised = 9, Learned = 10, Fallback = 11, None = 255
}
$enum: FaStampKind : u8 { Unverified = 0, Tabulated = 1, Proven = 2, Compared = 3, HeldOut = 4, Residual = 5 }
$enum: FaDiag : u16 {                                  # diagnostics bitset carried by every reply (8.6)
    Froissart = 1, IllConditioned = 2, Aliasing = 4, Stagnation = 8, NoiseFloor = 16, Runge = 32, Gibbs = 64,
    Extrapolating = 128, NonAnalyticFound = 256, Cancellation = 512, NegativeWeights = 1024, ParamEdge = 2048,
    TruncationDominated = 4096, Stale = 8192, Reserved = 32768
}

$enum: FastMatchSource : u8 { None = 0, PhfExact = 1, RegexFusion = 2, RegexText = 3, NamedClass = 4, Structural = 5, UserRule = 6, Handoff = 7, Probe = 8 }
$enum: FastNodeKind : u8 {
    Constant = 0,        # does not depend on the approximation variable(s)
    FunctionBody = 1,    # depends on an approximation variable: part of the function being approximated
    Parameter = 2,       # depends on a $param field (approximants are parametric: cache key includes the value or a symbolic slot)
    Data = 3,            # array / sample set / measurement vector
    Piecewise = 4,       # abs, sign, max, min, floor, ternary: breakpoints are singularity candidates
    Discrete = 5,        # integer / boolean / index: never approximated
    Opaque = 6           # foreign or unknown callee without summary: black box
}
$enum: FastFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, HasPole = 16, HasBranch = 32, FromText = 64, Noisy = 128,
    Even = 256, Odd = 512, Periodic = 1024, Positive = 2048, Expensive = 4096, Reserved = 32768
}

# ---------------- the single typed request every peer sends (10.1) ----------------
$struct: FaFunction {
    u8  repr;                  # FaReprKind
    u32 handle;                # AST node id / plan handle / sample-set handle / kernel handle
    u8  dim_in; u8 dim_out; u8 complex;            # 1: complex-valued (inputs or outputs)
    u32 eval_cost;             # relative cost of one evaluation (VIR cost units, from the callee summary); 0 = unknown
    u8  pure; u8 deterministic;                    # 1: evaluation has no side effects / is repeatable (required for caching and probing)
    u8  layout;                # FaLayout, meaningful for Samples
    u32 n_samples;             # for Samples / Moments / Coefficients
}

$struct: FaDomain {
    u8  kind;                  # 0 interval, 1 semi-infinite, 2 line, 3 box, 4 disc/annulus, 5 contour, 6 sphere/manifold, 7 scattered hull, 8 half-plane
    $arr[f64] lo; $arr[f64] hi;
    $arr[f64] breakpoints;                         # known points where smoothness fails (already split at by the caller)
    $arr[f64] sing_re; $arr[f64] sing_im; $arr[u8] sing_kind;       # declared singularities (location, FaSingKind)
}

$struct: FaAccuracyReq {
    f64 tol_abs; f64 tol_rel; u8 kind;             # FaAccuracy
    u8  norm;                  # FaNorm
    u8  rigor;                 # FaRigorWish
    f32 confidence;            # for ProbabilisticOk (e.g. 0.95)
    u8  digits;                # working precision request: 0 = f64, else extended digits (multi-precision for Stehfest-like methods)
}

$struct: FaBudget { u32 max_evals; u64 max_flops; u64 max_bytes; u64 wall_ns; u16 max_lanes; u16 max_degree; u64 seed; }

$struct: FaHints {                                 # features the caller already knows (never trusted without a probe unless `trusted`)
    f64 strip_width;           # analytic in |Im z| < d around the domain; 0 = unknown, +inf = entire
    u8  sing_kind; f64 sing_loc;
    u8  smooth; f64 smooth_order;
    u8  decay; f64 decay_rate;
    f64 omega;                 # oscillation frequency (phase derivative magnitude), 0 = none
    f64 noise_delta;           # noise norm bound or standard deviation; 0 = none; NaN = noisy, level unknown
    u8  noise_known;           # 1: noise_delta is a trusted level (enables the discrepancy principle)
    u8  trusted;               # 1: skip the probe for the hints given
}

$struct: FaRequest {
    u64 request_id;            # content hash of the payload: replies are pure functions of it (cacheable, deterministic)
    u8  target;                # FaTarget
    u8  transform;             # FaTransformKind when target is Transform / Inverse
    u8  order;                 # derivative order, fractional order x 100 in aux, integration dimension, ...
    FaFunction fn;             # the function (representation, 3)
    FaDomain domain;
    FaAccuracyReq acc;
    FaBudget budget;
    FaHints hints;
    f64 aux0; f64 aux1;        # target-specific: evaluation point t for Inverse, omega for oscillatory Integral, point x for Value, ...
    u64 peer_tree_sha_lo;      # SHA prefix of the requester's frozen tree (stale detection)
    u64 tc;                    # $tc coordinate
}

$struct: FaBound {
    u8  kind;                  # FaBoundKind
    u8  proof;                 # FaProof (non-zero iff kind == Rigorous)
    u8  norm;                  # FaNorm the bound is measured in
    f64 abs_err; f64 rel_err;
    f32 confidence;            # for Probabilistic: P(|true - estimate| <= abs_err)
    f64 lower; f64 upper;      # enclosure when a bracketing method gives one (Stieltjes / monotone bracket); NaN otherwise
}

$struct: FaDiagnostics {
    u16 flags;                 # FaDiag bitset
    f64 cond;                  # estimated condition number of the construction (collocation matrix, Vandermonde-like, inverse operator); NaN unknown
    f64 noise_floor;           # smallest attainable error given noise / rounding (NaN unknown)
    u32 doublets;              # Froissart pairs removed or flagged
    f64 alias_ratio;           # energy fraction beyond the Nyquist-like cut-off (NaN unknown)
    u8  param_rule;            # regularisation rule used: 0 none, 1 discrepancy, 2 L-curve, 3 GCV, 4 SURE, 5 manual
    f64 param_value;           # chosen regularisation parameter / threshold
}

$struct: FaStamp {
    u8  kind;                  # FaStampKind
    u8  n_methods;             # number of independent methods compared (>= 2 for Compared)
    u8  n_holdout;             # hold-out points / folds used
    f64 max_rel_disagreement;  # worst observed disagreement or hold-out residual
    u64 seed;                  # deterministic seed (node id, plan hash)
}

$struct: FaReply {
    u64 request_id;
    u8  result_kind;           # 0 value, 1 approximant handle, 2 coefficient set, 3 pole-residue model, 4 operator handle, 5 scheme (nodes+weights), 6 sample set
    f64 value_re; f64 value_im;
    u32 approximant;           # FaApproximant handle (0 if none): evaluator + derivative plan + cache entry
    u32 method_leaf;           # Functional-Approx Tree leaf ordinal of the method (the one whose error law was used)
    u32 method_pid;            # permanent id (6.8), stable across rebuilds
    FaBound bound;
    FaDiagnostics diag;
    FaStamp stamp;
    u32 evals; u64 flops; u64 bytes;               # actual cost spent
    u8  rung;                  # FaRung that produced the result
    u8  status;                # 0 ok, 1 tolerance not reached (best effort returned), 2 no method, 3 certify failed, 4 budget, 5 handoff failed
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: FastNodeHot {
    u32 rule;            # Functional-Approx Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # FastNodeKind
    u8  match_source;    # FastMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # FastFlag bitset
    u8  rung;            # FaRung that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: FastNodeCold {  # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 weight_node;     # node recognised as a quadrature weight function w(x) (Gauss-Christoffel fusion)
    u32 phase_node;      # node recognised as an oscillator phase g(x) in exp(i*omega*g(x))
    u16 guard_note;      # DomainGuard id from the tree, if any
    str note;            # human-readable match/selection trace (--emit=fa-trace only)
}

$struct: FaFeatures {    # the measured/declared feature vector (7.2): every field has a provenance bit
    f64 strip_width; f64 sing_loc_re; f64 sing_loc_im; u8 sing_kind; u8 smooth; f64 smooth_order;
    u8  dim; f64 omega; u8 decay; f64 decay_rate; f64 noise_delta; u8 noise_known; u8 layout;
    f64 est_rho;                                   # observed geometric convergence factor of a probe sequence (0 = none seen)
    f64 est_alg_p;                                 # observed algebraic order of a probe sequence
    u32 provenance;                                # bit per field: 0 declared-trusted, 1 declared-probed, 2 probed, 3 unknown
}

$struct: FaErrorLaw {    # a catalog error statement in executable form (7.3)
    u32 leaf;            # catalog leaf the statement came from
    u8  form;            # 0 geometric C*rho^-N, 1 algebraic C*N^-p, 2 root-exponential exp(-c*sqrt N), 3 double-exponential exp(-c*N/ln N),
                         # 4 strip trapezoid 2*K/(exp(2*pi*d/h)-1), 5 Monte Carlo N^-1/2, 6 QMC (ln N)^d / N, 7 exact for finite class (N >= n0), 8 rate-in-noise delta^(2mu/(2mu+1))
    f64 c0; f64 c1;      # constants (prior values from the catalog text; refit by the probe)
    u32 hypothesis;      # hypothesis-check program id (what must be true for the law to apply)
    u8  rigorous_proof;  # FaProof this law can earn when its hypotheses are verified (0 = never rigorous)
}

$struct: FaApproximant {
    u64 key;             # cache key (9.3)
    u8  family;          # 0 barycentric-rational, 1 pade, 2 sinc/DE, 3 rbf, 4 wavelet, 5 spline, 6 exp-sum, 7 gp, 8 neural, 9 flow, 10 regularised-solution, 11 scheme (nodes/weights)
    FaDomain validity;   # where the error bound holds (outside: E16114)
    FaBound bound; FaDiagnostics diag;
    u32 eval_program; u32 deriv_program;           # evaluator and (optional) derivative evaluator
    u32 coeff_buf; u32 node_buf;                   # coefficients, nodes (immutable, shareable)
    u32 n_dof; u64 build_flops;
}

$struct: FaPlan {
    u64 plan_hash;                  # content hash of (def, request, tol, rigor, tree_sha, peer_sha, precision, seed, O-level)
    u8  target;                     # FaTarget
    u32 n_results;
    $arr[FaReply] results;          # post-order; the last one answers the request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;
    $arr[u32] trail;                # (rung, method_leaf, status) triples in deterministic order
}

$struct: FunctionFaSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  smooth_class;               # if the function is used as a function to approximate: FaSmooth-style tag (monotone summary)
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST and the IST: all FAST arrays are *parallel arrays over region-dense indices*. The build step assigns each approximation-region node a dense index (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region), so memory scales with the sum of function bodies being approximated, not with the AST. `FastNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `FaReply`/`FaApproximant` records are sparse (one per request plus one per reduced sub-request) and **large buffers (coefficients, nodes) live outside the plan** in the approximant cache so that equal approximants are shared (9.3).

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes and numeric-fallback sites; assign `node_kind` relative to each request's variable set; `height`; hash-cons id | per function | FAST skeleton, `ExprDag` view |
| B | **Match** | For each region node: tree PHF -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Feature** | Declared hints + **probe**: singularity and breakpoint scan, strip-width estimate, smoothness/decay/oscillation, noise estimate, layout detection (7.2) | per request (budgeted evaluations, interval arithmetic where the body is symbolic) | `FaFeatures` |
| D | **Select & build** | Selection ladder with the cost model (7, 9): invert error laws, race candidates, construct the approximant (or value) | per request (tasks) | approximant / value, unverified bound |
| E | **Certify** | Certification ladder (8.3): a-posteriori residual, hold-out, two-method comparison, interval bound; assign bound kind and stamp | per result | stamped `FaReply`s |
| F | **Emit** | Instantiate evaluators through `FaEmitter` into VIR / bytecode / evaluator kernels (13); insert into the approximant cache | per function/target | code objects |

Stages E and F never publish a result whose `FaBound.kind == Rigorous` without a non-zero `FaProof` that the certification re-checked, and never publish `Unverified` unless `FastConfig.allow_unverified = 1`; such results are flagged and excluded from the shared L1 cache and from exactness audits.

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
            if is_request(n): open_request(n)     # records target, representation, domain, accuracy, budget; marks its function sub-DAG as region
```

- **No recursion** (deep generated expressions cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`. Equal sub-expressions get one id: the basis for CSE, for the **approximant cache** (equal functions share one approximant, 9.3) and for the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (same canonicalizer as the GST and IST so that keys match the catalog's key32): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `a**x -> exp(x*ln(a))` for constant `a`, associative-commutative operands sorted by hash-cons id. Catalog method names (`Tanh-sinh (DE)`, `AAA greedy support selection`, `Fixed Talbot Measured Accuracy`) are keyed by their normalised text.
- **SSA versioning**: assignments re-bind names; an approximation variable bound by a request is a fresh *bound* variable.
- **Variable sets**: a request names its approximation variables `V = {x}` (`{x, y, ...}` for multivariate functions; `{s}` for transform data). A node is `FunctionBody` if it depends on a member of `V`; `Parameter` if it depends only on other symbols that vary (a `$param` field); `Data` for arrays and sample sets; `Constant` otherwise.

## 4.3 Statements and assignments

| Source form | FAST handling |
| :--- | :--- |
| `y <- approximate(f, dom, tol);`, `y = ...;`, `e -> y;`, chained `a <- b <- e;` | one definition `y#k := request`; the plan result (value or approximant handle) is bound to `y#k`; later uses of an approximant handle are *calls* of its evaluator (a `FunctionBody` node whose class is the approximant's family) |
| `(a, b) <-- (fit(x1, y1), fit(x2, y2))`, `-->` | arity-checked parallel definitions; independent tasks, shared CSE |
| compound assignment `s += quad(...)`, `++ / --` | desugared to `s#k+1 := s#k op request`; `++`/`--` are `Discrete` |
| `+++` cumulative sum | `Discrete` path; a cumulative *integral* on a grid is an `Integral` request over `Samples` |
| assignment into a place (`a[i] <- ilt(F, t_i)`) | the request is hoisted; the place update is a plain store |
| `$const` / `$comptime` target | the request is evaluated at compile time when its inputs are constants; the value (and its bound) is folded as a constant carrying its `FaBound` |

## 4.4 Control flow

| Construct | FAST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside the function being approximated** | `Piecewise`: breakpoints are **singularity candidates** for Stage C (a jump or kink at a breakpoint is a `FaSingKind`); the planner splits the domain at them (the solve engine supplies roots of predicates) and approximates each piece (piecewise methods: splines, wavelets, per-piece DE) |
| `$if` around a request | planned once per branch; both plans are cached |
| `$switch` / `$match` on the function | arm-wise split as for `$if` |
| `$loop`, `$for`, `$while`, for-each containing a request | **loop-invariant function** (hash-cons id independent of loop state): the approximant is built once, outside the loop; **loop-variant with the loop variable as a parameter**: one *parametric* approximant (bivariate, or a family indexed by the parameter; cache key includes the parameter slot) or a vectorised kernel; **many evaluations of one pure function at points of one smooth domain** is a *surrogate opportunity* (4.5, opt-in) |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan |
| `$yld` generators | a request inside a generator is planned once; each resume re-evaluates with new parameters |
| `$try / $catch / $finally`, `$defer` | `FaError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; an approximant inside a stage is planned with the stage's own FAST; no approximant crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is a function to approximate or data to fit:
1. *Intrinsic / library method* with a catalog leaf (`pade`, `aaa`, `rbf_interp`, `dwt`, `cwt`, `sinc_interp`, `tanh_sinh`, `gauss_laguerre`, `ilt_talbot`, `tikhonov`, ...) -> matched by section 6 (`PhfExact` or `NamedClass`) and used as a **method pin** (the caller chose the method: the selection ladder is skipped, the certification ladder is not).
2. *User function used as the function to approximate* `approximate(f, dom, tol)` with `f` a `$fn` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget`, giving an `Ast` representation (a better probe: interval arithmetic and the derivative GST are available), else summarized (`FunctionFaSummary`): control flow becomes `Piecewise`, loops/mutation/foreign calls become `BlackBox` (`Opaque`, pure assumed only with the `pure` attribute).
3. *Recursive function (SCC)* -> black box with the call as the evaluated kernel; summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque` black box: require `@approx_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST and `@integ_rule` in the IST) or an explicit `pure` annotation to cache, else **no caching** (an impure black box is re-probed per call) and error `E16111` if no method applies.
5. **Surrogate opt-in** `@approximate(tol=..., domain=...)` (**PENDING CONVENTION**) on a pure function: the FAST replaces calls by the certified approximant **only when the stamp is `Proven` or the caller accepts `Estimated`**, and always keeps the original as the fallback outside the validity domain (`FA_GUARD`, the analogue of the IST's region guard). The FAST never substitutes an approximant for a function without this attribute.

**Classes (`$cls`).** `$param[...]` fields read by the function being approximated are **`Parameter`** nodes: the approximant is parametric (cache key includes either the parameter value, or a symbolic slot when the method supports parameter-dependence, e.g. a rational approximant whose poles move with the parameter and are recomputed cheaply). Each `$mtd` gets its own FAST/summary keyed by `(impl, method, instantiation)`. A `ClassFaSummary` unions the requests of all methods. Virtual dispatch uses the concrete summary when devirtualized, else the conservative union. Classes that hold **data** (`$pbuf`, sample arrays) make the buffer a `Data` node; mutation of the buffer invalidates every approximant built from it (9.3).

## 4.6 Equations and implicit constructs

| Construct | FAST handling | Catalog parts used |
| :--- | :--- | :--- |
| Linear system `A x = y` with noisy `y` (deconvolution, differentiation as inversion) | `Inverse` request over `MatrixFree` or matrix `Data`: regularised inversion (7.9) | P15, P24 |
| Kernel sum `sum_j w_j k(x_i, y_j)` (`$einsum` over a kernel) | `OperatorApply`: fast summation / H-matrix / NUFFT by kernel smoothness and dimension (7.7) | P09, P17 |
| Time-series snapshot pairs `(x_k, x_{k+1})` | `Fit` of the Koopman / DMD operator (exponential-sum model) | P12.C03-C04, P24.C03 |
| Invertible map `y = F(x)` with Jacobian | flow construction or inversion with the round-trip monitor (7.10) | P16, P20 |
| Delay/transport kernels `exp(-a*s)` in a Laplace-domain function | flagged: Talbot fails on delays (catalog leaf 2259); the planner shifts by the delay analytically before inversion (7.8) | P13.C03 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the FAST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant | `Constant` | none |
| identifier equal to an approximation variable | the variable `V` | `FunctionBody` | none (class `V`) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| array / `$pbuf` / sample set / measurement vector | data to interpolate, fit, regularise | `Data` | P03, P06, P15 |
| `a + b`, `a - b`, `-a` | linearity of the approximation operator (approximate parts separately only if their features differ: a smooth part plus a singular part) | `FunctionBody` | structural splitting (7.4) |
| `a * b`, `a / b` | weight recognition (`w(x) g(x)`), fusion; rational quotients go to the rational rung | `FunctionBody` | Gauss-Christoffel, Pade, AAA |
| `a ** b` | endpoint-singularity detection (`x**alpha`), `exp` growth, branch behaviour | `FunctionBody` | sinc/DE, Talbot (multivalued) |
| `a // b`, `a % b`, bit/shift/compare/logical | `Discrete` unless inside a predicate | `Discrete` | none |
| `abs`, `sign`, `max`, `min`, `floor`, `ceil`, `round`, ternary, `$match` | piecewise: breakpoints are kinks/jumps | `Piecewise` | 4.4 |
| `f(args)`, `obj.m(args)` | library method (method pin), user callee (inline or summary), black box | by callee | 4.5, section 6 |
| `x \|> f \|> g` | composition: strip width composes (`d_g` through `f`'s derivative bound, 7.2) | `FunctionBody` | structural |
| `approximate(...)`, `fit(...)`, `interp(...)`, `ilt(...)`, `quad(...)`, `regularize(...)`, `$eval("approx ...")` | **a request** | request | 6.6, 6.7 |
| `integrate(...)` / `diff(...)` / transform calls **that a peer engine could not close** | a **peer-marked numeric-fallback site**: the peer sends `FaRequest` (10.1) | request | 10 |
| `sum(...)`, `prod(...)`, `a[i]` over an index | summation: `Extrapolate` only when the summand sequence is accelerated (10.5) | `Discrete` / request | P01.C01 (Wynn, Shanks) |
| `A @ B`, `$einsum`, `$eigval`, `$diagconv` | matrix-valued function / operator: `OperatorApply` or contour-integral matrix function (Talbot-type rational approximation of `f(A)`, leaf 227) | `FunctionBody` (matrix) | P01.C06, P09, P10 |
| `(a, b, c)` tuple | vector-valued function (componentwise or joint rational/kernel fit) | `FunctionBody` | structural |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the FAST adds no statement kinds, it only recognizes **where a request sits** and what function it concerns. `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.17) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment) |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Peer-engine messages (`FaRequest`) | decoded directly into a request record; the function is an AST node, a plan handle or a data handle owned by the requester |
| Measured data (CSV/sensor streams, `$pbuf`, tensors) | `Data` nodes; `StreamOnline` layout requires the online methods only (RLS/GP update, streaming DMD) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the FAST runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every part and chapter of `functional-approx.md` / the Functional-Approx Tree

*Computed* (heuristic classification of the 2780 leaves by text; priority order `warn`, `table` (row-kind leaf), `law`, `recipe`):

- `warn` (88) = leaf whose text states a **failure mode, instability, counterexample or restriction** (`fails`, `unstable`, `diverges`, `spurious`, `cannot`, ...): these leaves become **guards** of the hypothesis checks in 7.3 (for example *Fixed Talbot Failure For Oscillatory f*, leaf 2258; *Talbot Failure For Delays*, leaf 2259; *Froissart Doublets*, leaf 17).
- `law` (842) = rule stating an **error, convergence, stability, rate, bound or condition**: these leaves feed `FaErrorLaw` records (7.3) and the certification bounds (8).
- `recipe` (740) = rule describing an algorithm, formula or construction: the *method body* the builder instantiates.
- `table` (1110) = table row (`LeafKind::Row`) without a failure statement: parametrised families and comparison rows reached by name or head.

| part | chapters | leaves | rules | rows | table | law | recipe | warn | how the FAST reaches them |
|:---|---:|---:|---:|---:|---:|---:|---:|---:|:---|
| P01 | 7 | 246 | 35 | 211 | 203 | 16 | 17 | 10 | rung 4 Rational: C01-C02 Pade rules and standard-function table (exact `[L/M]` rows = `Table` hits), C03 continued fractions, C04 minimax/Zolotarev (`Estimated` unless Remez certificate), C05 barycentric/Thiele, C06 AAA / Krylov / vector fitting / Loewner (black-box poles), C07 branch-cut theory (hypothesis for Stahl-type rates) |
| P02 | 7 | 237 | 35 | 202 | 200 | 13 | 22 | 2 | rung 7 Multiscale: C01 MRA rules, C02-C03 family tables, C04 CWT, C05 thresholding/risk (noise rules), C06 connection coefficients and vaguelettes (derivative/inverse back-end), C07 ridgelets/curvelets/shearlets (geometric features) |
| P03 | 4 | 160 | 33 | 127 | 126 | 21 | 11 | 2 | rung 6 Kernel: C01 positive-definiteness and convergence rules, C02 RBF table, C03 RKHS/GP/scalable approximations (GCV, Bayesian quadrature variance), C04 RBF differentiation and collocation |
| P04 | 2 | 59 | 32 | 27 | 27 | 11 | 20 | 1 | rung 4/5: Prony, matrix pencil, ESPRIT (exponential-sum fit, `PolesResidues`), exponential-sum kernel approximations |
| P05 | 3 | 77 | 24 | 53 | 53 | 13 | 11 | 0 | rung 3 StripAnalytic: C01 sampling theorem and aliasing rules, C02 sinc table with Stenger error laws, C03 tanh-sinh / DE quadrature and DE-sinc |
| P06 | 2 | 152 | 41 | 111 | 110 | 17 | 22 | 3 | rung 5 Smooth: B-spline/NURBS/subdivision rules and table (piecewise polynomial/rational forms; local control; known breakpoints) |
| P07 | 22 | 479 | 352 | 127 | 127 | 148 | 192 | 12 | `Derivative` target: RBF-FD, sinc/barycentric differentiation matrices, complex step, finite-difference weights, SPH/MLS, fractional derivatives, wavelet connection coefficients, stochastic gradient estimators, Koopman/NN/GP surrogates; AD chapters (C03, C04, C21) are *handed to the derivative GST* (the FAST holds their error/semantics statements only) |
| P08 | 16 | 428 | 364 | 64 | 61 | 205 | 144 | 18 | `Integral` target: DE, Gauss-Christoffel, product/PV integration, Bayesian/kernel quadrature, QMC discrepancy theory, MC in function space, asymptotic contour/Laplace, wavelet quadrature, Levin/Bessel-Filon, sparse grids/cubature, learned integration, benchmark/test tables (C08, C13-C16) |
| P09 | 8 | 172 | 136 | 36 | 36 | 85 | 46 | 5 | `OperatorApply` / forward transform: FMM, fast-summation pair table, H-matrices, butterfly, NUFFT spreading, FFTLog/Hankel via log mapping, wavelet compression |
| P10 | 4 | 75 | 53 | 22 | 21 | 33 | 16 | 5 | rung 4: Pade of the exponential and delay, Krylov moment matching / model-order reduction, method comparison table |
| P11 | 3 | 53 | 42 | 11 | 11 | 21 | 21 | 0 | `Transform` (Radon, Abel, Hilbert): filtered back-projection, wavelet-vaguelette, TV tomography; ill-posed back-end (7.9) |
| P12 | 5 | 95 | 78 | 17 | 16 | 38 | 39 | 2 | rung 10 Learned: neural operators (DeepONet/FNO), Koopman/DMD, kernel mean embeddings, random features; error decomposition rules |
| P13 | 6 | 70 | 57 | 13 | 12 | 30 | 19 | 9 | `Inverse` / Laplace: conditioning framework, Bromwich-trapezoid/Euler, Talbot family, real-axis (Stehfest, Gaver, Gaver-Wynn-rho), Laguerre/Weeks, comparison table (selection by condition, 7.8) |
| P14 | 2 | 28 | 22 | 6 | 6 | 9 | 11 | 2 | `Inverse` Mellin/Z/Hankel/Abel numerics (7.8) |
| P15 | 5 | 124 | 109 | 15 | 15 | 48 | 56 | 5 | rung 9 Regularised: ill-posedness theory (Picard, Hadamard), deconvolution, Tikhonov/TV/sparsity variational methods, wavelet-vaguelette, method comparison (7.9) |
| P16 | 4 | 92 | 81 | 11 | 11 | 37 | 37 | 7 | rung 10 Learned: change of variables/coupling flows, residual/continuous flows, inversion of learned maps, architecture table |
| P17 | 2 | 28 | 13 | 15 | 15 | 12 | 1 | 0 | Green-function kernel/expansion pair table and scalable kernel rules (Nystrom, random features): rung 6 / `OperatorApply` |
| P18 | 3 | 30 | 4 | 26 | 26 | 0 | 4 | 0 | closed-form Radon and Koopman examples: `Table` hits and test oracles |
| P19 | 4 | 41 | 29 | 12 | 12 | 19 | 7 | 3 | inversion benchmarks (measured errors) and classical ill-posed problems: test oracles and the *measured* error-law constants of 7.8-7.9 |
| P20 | 2 | 28 | 6 | 22 | 22 | 1 | 5 | 0 | elementary invertible maps and Jacobians: `Table` hits for flow components and change-of-variables checks |
| P21 | 2 | 22 | 22 | 0 | 0 | 15 | 6 | 1 | forward-transform quadratures and adaptive tree structures: `Transform` back-end (7.7) |
| P22 | 1 | 16 | 16 | 0 | 0 | 11 | 5 | 0 | Newton/fixed-point inversion of matrices and operators: `Inverse` for operators (7.9) |
| P23 | 1 | 9 | 9 | 0 | 0 | 7 | 2 | 0 | Laplace-asymptotic and Tauberian inversion: asymptotic `Inverse` for large/small `t` (7.8) |
| P24 | 5 | 59 | 59 | 0 | 0 | 32 | 26 | 1 | stability measures, neural-operator theory, Koopman/DMD supplement, regularisation supplement, flow/manifold supplement: guards and certification bounds |
| **total** | **120** | **2780** | **1652** | **1128** | **1110** | **842** | **740** | **88** | |

The 24 parts group into **eight target families** (*computed*): basis families `P01-P06` 931 leaves; derivative `P07` 479; integral `P08` 428; forward transforms and fast summation `P09, P10, P11, P17, P21` 350; operator learning `P12, P18` 125; inverse transforms `P13, P14, P19, P22, P23` 164; ill-posed inversion `P15, P24` 183; flows and invertible maps `P16, P20` 120 (sum 2780). Chapter-level leaf ranges are in the container's section 16.1; the table above binds every one of the 120 chapters through its part.

---

# 6. THE MATCHING ENGINE (FUNCTIONAL-APPROX TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Discrete` | `O(1)` | no match needed |
| 2 | **Functional-Approx Tree PHF** on canonical key32 (container section 7: lookup by method name, e.g. `Tanh-sinh (DE)`, `Gauss-Laguerre Rule`, or by exact table-row text such as `exp(z), [2/2]`), then canonical-hash verification (constants such as `L, M, alpha, beta, omega` bound as *parameters* of the leaf) | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | Node head is in the **fusion-trigger set** (`mul`, `div`, `exp`, `pow`, `call:k`, `call:J_nu`, ...) -> regex fusion transition (6.4), verified structurally (exponent range, weight positivity, phase non-stationarity, equality marker) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/method reference -> `lookup_name` (method pins such as `aaa`, `tikhonov`, `ilt_talbot`) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, scale, composition, parametric, piecewise split) | `O(1)` | `Structural` |
| 6 | `@approx_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (closed form possible: derivative GST / IST / transform engine, tried **before** any numeric method) | `O(1)` decision + async task | `Handoff` |
| 8 | **Probe** (7.2): features are measured by evaluating the function; the class is the measured feature class | `O(budgeted evals)` | `Probe` |
| 9 | none of the above and the budget forbids probing | — | error `E16111` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size. A node whose closed form exists is **not approximated**: step 7 gives precedence to exact engines; the FAST is entered only when they report no method (or when the caller pinned a numeric method).

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (weight `x**a * exp(-x)`, phase `exp(i*w*g)`, kernel `exp(-(e*r)**2)`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**; the *non-regular* conditions specific to approximation (exponent `> -1` for a Gauss weight, positivity of a weight on the interval, `g'(x) != 0` for a Levin phase, positive-definiteness of a kernel, the Stieltjes moment test, the strip-width inequality) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the FAST.

## 6.3 The flat-line grammar (ASCII, one line per node or per request)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "cast:" type | "sel" | "req:" target | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "V"        # an approximation variable
             | "C"        # constant w.r.t. the variable set | "C0" "C1" "C2" "Chalf" "Cm1"   # value-specialised constants
             | "L"        # affine in V
             | "E"        # entire function of V (exp/sin/cos/sinh/cosh compositions with polynomial arguments)
             | "R"        # rational function of V (meromorphic with poles from the denominator)
             | "A"        # algebraic-branch class: V**alpha (alpha non-integer), sqrt/log of polynomial; carries "Ae" (endpoint) or "Ai" (interior)
             | "X"        # decaying-exponential factor exp(-a*V) or exp(-a*V**2) (a weight candidate)
             | "O"        # oscillator exp(i*w*g(V)) / sin(w*g) / cos(w*g) / J_nu(w*V) with g' != 0 candidate
             | "P"        # piecewise: abs/sign/min/max/floor/ternary (breakpoints)
             | "K"        # kernel k(x, y) with a recognised radial / stationary family
             | "S"        # sample set (Data node);   "Sn" noisy samples, "Ss" scattered, "Sg" gridded
             | "M"        # moment sequence;          "Q" coefficient sequence
             | "T"        # transform data F(s) callable;  "Tr" real-axis only data
             | "G"        # general inner-function candidate (composition)
             | "W"        # parameter-dependent constant ($param field)
             | "U"        # unclassified function sub-expression;  "B" black box;  "D" discrete
fusion-state:= "F" ident
leaf-class  := "K" digits                             # class of catalog leaf ordinal n
```

The class lattice used by verify is `V < L < E < R < U`, with `A`, `O`, `P`, `K` separate and `U`/`B` above all (`U` may later be proved `E` or `R` by probing, never the reverse). **Request lines** use `req:<target>/<n> <repr> <domain> <accuracy>` with `repr in {Rast Rsamp Rbox Rker Rcoef Rmom Rtd Rmf}`, `domain in {Dfin Dsemi Dline Dbox Ddisc Dscat}`, `accuracy in {Aabs Arel Adig} x {Xrig Xest Xprob}`.

| Source subexpression / request | Flat lines (bottom-up) |
| :--- | :--- |
| `exp(-x)` | `neg/1 V` -> `L`; `call:exp/1 L` -> `X` |
| `x**(-1/2) * exp(-x)` on `(0, inf)` | `pow/2 V Chalf'` -> `Ae`; `call:exp/1 L` -> `X`; `mul/2 Ae X` -> **`K(Gauss-Laguerre, alpha = -1/2)`** (verify `alpha > -1`) |
| `sin(50*x) * g(x)` | `call:sin/1 L` -> `O`; `mul/2 O U` -> **Levin / Filon candidate**, verify phase `g' != 0` |
| `exp(-(e*r)**2)` | `sub/2 V V'`, `abs/1 ...`, `pow/2 ... C2`, `neg/1`, `call:exp/1` -> **`K(Gaussian RBF)`** |
| `1/(1 + 25*x**2)` | `pow/2 V C2` -> `R`; `add/2 C1 R` -> `R`; `div/2 C1 R` -> `R` -> **rational rung**, poles `+-i/5` give strip width `0.2` |
| `abs(x)` or `sqrt(x)` near `0` | `abs/1 V` -> `P` -> kink; `pow/2 V Chalf` -> `Ae` |
| `req:integral/3 Rast Dfin Aabs Xest` with `mul/2 Ae R` integrand | endpoint-algebraic times analytic: **tanh-sinh** candidate |
| `req:inverse/3 Rtd Dsemi Adig Xest` with `T` of class branch cut on the negative axis | **Talbot** candidate |
| `req:inverse/3 Sn ... Xprob` | noisy data: **regularised** rung, discrepancy needs `noise_known` |

## 6.4 Compiling the rule automaton (`FastRuleAutomaton`)

At build time the tree (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[VLE]`); `U` accepts any function class.
- **Pattern generation from catalog text**: unlike the IST (rows are formulas of an integrand) the FAST catalog is mostly *methods with conditions*, so the generator produces patterns only from the **kernel, weight and map tables**: the Gauss-Christoffel rules (P08.C02, 32 leaves), the RBF table (P03.C02, 33), the radial-kernel derivative table (P07.C02, 22), the classical RBF families (P07.C18, 17), the Green-function kernel pairs (P17.C01, 15) and the elementary invertible maps (P20.C01, 22): **141 leaves** (*computed*). Constants `alpha, beta, eps, tau, d` map to `C`; `r = norm(x - x_j)` to the distance placeholder; side conditions (`alpha > -1`, `eps > 0`, `tau > d/2`) become **`DomainGuard`s** attached to the leaf. All other leaves are reached by name (`name-*` shard) or by the selection ladder.
- **Priority** = number of non-placeholder tokens (more specific wins; `Chalf` beats `C`); ties by catalog order (deterministic). Gauss-Laguerre `alpha = -1/2` beats generic Gauss-Laguerre.
- **Verify** (`verify_kind`): after a regex candidate an exact structural check runs against the hash-consed node: arity, constant values, equality-marker truth, **weight positivity and integrability** on the interval, **phase non-stationarity** `g'(x) != 0` (the derivative GST supplies `g'`), positive-definiteness of a recognised kernel (the leaf states it), and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 141 table-derived patterns + the built-in fusion families below (about 20) against `RegexLimits.max_set_patterns = 4096` -> `ceil(161 / 4096) = 1` shard; the hot set holds only fusion-trigger transitions (target: tens of patterns).
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the tree SHA-256 (`657be90f...`, section 19).

### Built-in fusion families (each target is a catalog leaf or rule)

| Family | Trigger | Target | Verify |
| :--- | :--- | :--- | :--- |
| Series + epsilon -> Pade | `Q` (coefficients) with Wynn/Shanks/Aitken call or partial sums `S` of a power series | *Wynn Epsilon Pade Link* (leaf 22): `eps_(2k)^(n) = [n+k/k](z)`; *Aitken* (34) = `[n+1/1]` | series is a power series at the expansion point; table `[L/M]` coefficient solve |
| Moments -> Gauss quadrature | `M` (Hankel moment sequence) | *Pade and Gauss Quadrature* (29): `[n-1/n]` = `n`-point Gauss rule | Hankel determinants `> 0` (Stieltjes) |
| `x**a (1-x)**b` weight | `mul/2 Ae Ae'` | *Gauss-Jacobi Rule* (1445) | `a, b > -1` |
| `x**a exp(-x)` weight | `mul/2 Ae X` | *Gauss-Laguerre Rule* (1446) | `a > -1` |
| `exp(-x**2)` weight | `X` of quadratic argument | *Gauss-Hermite Rule* (1447) | decay of remaining factor (1449) |
| `ln(x)`-weight or `1/(x-s)` kernel | `call:log/1 V`, `div/2 C1 sub` | product integration / PV rule (1469, 1474) | singular point location |
| oscillator `exp(i w g)` | `O` | Levin collocation (1702) / Bessel Filon (1710) | `g' != 0`, `w` large |
| `J_nu(k x) g` | `call:J_nu` | Levin for Bessel (1704) / Hankel quadrature (P09.C07) | `nu`, decay |
| radial kernel in a data fit | `K` with `Ss` | RBF interpolation (P03.C01) | strict positive-definiteness, shape parameter range |
| `K` summed against weights | `OperatorApply` over `K` | FMM / treecode / H-matrix (P09) | asymptotic smoothness of `k` |
| `T` with delay factor `exp(-a s)` | `mul/2 X T` | shift by `a`, then Talbot on the delay-free part (counters leaf 2259) | `a > 0` real |
| `S` noisy + operator | `Sn` + `Rmf` | Tikhonov / TV / WVD by homogeneity (P15) | noise-level provenance |
| two equal sub-requests | `=` marker on request lines | one shared approximant (cache, 9.3) | hash-cons equality of function **and** accuracy class |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Across *functions* and across *requests* there is no ordering. Stage C probes of different requests also run in parallel. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, peer-supplied text)

For request **text** there is no AST yet. The FAST uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|@\*|@@|\*@|<-{1,3}|-{1,3}>|[-+*/%@^<>=!&|(),\[\]:.]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= approx|fit|interp|ilt|integral|diff|transform|regularize|tol|rigorous|estimated|digits|noise|inf
```

The grammar of an approximation request in text is `target "(" expr { "," option } ")"` with options `tol=..`, `rel=..`, `digits=..`, `rigorous`/`estimated`, `noise=..`, `method="<catalog name>"`, `t=..`, `dom=lo..hi` (the `..` operator is the catalog's range separator). It is parsed by the Pratt parser as a request node. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16116`). Only linear-time engines are used, so hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`FastBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to tree leaves, for leaves that cannot be recognised from shape alone:

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `approximate`, `fit`, `interp`, `quad`, `nquad`, `ilt`, `invert`, `regularize`, `deconv`, `fastsum`, `$approx` (**PENDING CONVENTION**), `$eval("approx ...")` |
| Rational / series | `pade`, `aaa`, `ratfit`, `remez`, `vecfit`, `loewner`, `wynn`, `shanks` (P01, P10) |
| Basis methods | `sinc_interp`, `rbf_interp`, `gp_fit`, `spline`, `nurbs`, `dwt`, `cwt`, `prony`, `esprit` (P02-P06) |
| Differentiation | `rbf_fd`, `complex_step`, `fd_weights`, `sph_grad`, `frac_diff` (P07) |
| Quadrature | `tanh_sinh`, `gauss(w=...)`, `kronrod`, `levin`, `qmc`, `smolyak`, `bq`, `laplace_approx` (P08) |
| Transforms / fast | `fmm`, `hmatrix`, `nufft`, `fftlog`, `radon`, `abel` (P09, P11, P14) |
| Inverse Laplace | `ilt_talbot`, `ilt_stehfest`, `ilt_gwr`, `ilt_euler`, `ilt_weeks` (P13) |
| Inverse problems | `tikhonov`, `tsvd`, `tv_denoise`, `wvd`, `landweber` (P15) |
| Learned | `deeponet`, `fno`, `edmd`, `dmd`, `flow` (P12, P16) |

An unbound intrinsic with no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `functional-approx-regex.csv`, `functional-approx-regex-sets.csv`, `functional-approx-id-map.md`. **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** `functional-approx.md` has no id column, so the FAST allocates ids by the same word layout `word32 = bank << 16 | pid` with `bank = 0x0007` for the core catalog (bank table: Fourier engine section 3.2; 0x0000 belongs to the derivative id map) and `pid = block << 8 | slot`, where **`block` = global chapter index** (the 120 chapters, in catalog order, take blocks `0x00..0x77`) and `slot` = position of the leaf in its chapter, appended **never reused**. The largest chapter (P07.C13, 53 leaves) fits in one 256-slot block, leaving blocks `0x78..0xFF` (136 blocks) for growth and new chapters. A regex hit carries the permanent id, resolved to the leaf through the tree's `pid_to_leaf[]` table; ordinals change on rebuild, ids do not. `FaReply.method_pid` reports the id.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | request text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / method name | candidate leaf | binding table (6.7), method pins |

---

# 7. THE METHOD-SELECTION LADDER

## 7.1 Order, rung contract and early exit

A request that is not satisfied by a cache hit or an exact table hit enters the **ladder**. Each rung takes a request plus the feature vector and returns one of: **Result** (a value or approximant with a bound), **Reduced** (a new, simpler sub-request: split at breakpoints, remove a delay, subtract a singular part), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are gated by features; among the gated candidates the cost model (9.2) orders by *predicted cost to reach the tolerance* (the inverted error law, 7.3), so the default order below only breaks ties.

| # | Rung (`FaRung`) | Applies when | Methods (parts) |
| :-: | :--- | :--- | :--- |
| 0 | `Cache` | an approximant for the same function hash, a covering domain and an accuracy class at least as strict exists and is valid (9.3) | none |
| 1 | `Table` | exact catalog row: `Pade` of `exp`/`log`/`sqrt`, benchmark rule tables, Kronrod/Gauss node rows, exact Radon/Koopman examples, `[L/M]` standard functions | P01.C02, P08.C08/C14, P18 |
| 2 | `Structural` | linearity split (smooth part + singular part), symmetry (even/odd halves the work), change of variable (map to `(-1,1)`, log mapping), delay removal | P05.C02, P09.C07 |
| 3 | `StripAnalytic` | function analytic in a strip around a real line or in a neighbourhood of an interval; endpoint singularities allowed | trapezoid/sinc, tanh-sinh and DE-sinc, Talbot contours (P05, P08.C01, P13.C03) |
| 4 | `Rational` | poles, branch cuts or small strip width: rational methods beat strip methods; sample or series access | Pade, AAA, barycentric, Krylov, Prony (P01, P04, P10) |
| 5 | `Smooth` | only finite smoothness, known breakpoints or local control | splines/NURBS (P06), finite differences beyond polynomial exactness (P07.C06) |
| 6 | `Kernel` | scattered data, any dimension, kernel structure | RBF/RKHS/GP (P03), RBF-FD (P07.C01), Nystrom/random features (P17) |
| 7 | `Multiscale` | localised features, edges, spikes; compressible operators | wavelets and relatives (P02, P08.C09, P09.C08) |
| 8 | `Sampling` | dimension too high for tensor rules, or integrand expensive and smooth enough for a surrogate | QMC/RQMC, sparse grids, Genz-Malik, MC, Bayesian quadrature (P08.C04-C06, C11) |
| 9 | `Regularised` | `Inverse` over noisy data or ill-posed operators | Tikhonov, TSVD, TV, sparsity, WVD, iterative (P15, P24) |
| 10 | `Learned` | operator learning or data-driven dynamics where nothing above applies | DeepONet/FNO, Koopman/EDMD, flows (P12, P16) |
| 11 | `Fallback` | all above `Pass` | adaptive Gauss-Kronrod subdivision via the integral peer (polynomial family), generic spline fit, with the flag `Fallback` and bound kind at most `Estimated` |

For `rigor = RigorousRequired` the ladder is **restricted to the rungs and methods that can earn a `FaProof`** (7.13); if none applies the reply is `E16115` (never a silently downgraded `Estimated`). For `Learned` the highest attainable bound kind is `Estimated` unless a hold-out certificate with a stated confidence is requested (then `Probabilistic`).

**Reduction measure.** Every `Reduced` step must lower a well-founded measure `mu(request) = (dimension, domain pieces, singular-set size, budget left)` in lexicographic order; a rung that cannot show a decrease returns `Pass`. The global **termination guard** limits the ladder to `ladder_budget` rung applications (target default 128) and `refine_budget` refinement levels per rung (target default 24) before `E16117`.

## 7.2 Stage C: feature extraction (declared, then probed)

Each feature has a **declared** value (from `FaHints`, from the AST, from catalog row conditions) and a **probed** value; the probe wins when they disagree beyond a factor (the hint is then reported as a diagnostic, `trusted` hints are never overridden). Probes are deterministic (seed from node id and plan hash) and budgeted (`probe_budget`, target 5% of `max_evals`, at least 64).

| Feature | Declared source | Probe (cost) | Uses |
| :--- | :--- | :--- | :--- |
| **Analytic strip width `d`** | AST: poles of rational parts (the partial-fractions peer supplies denominator roots, e.g. `1/(1+25x**2)` -> `d = 0.2`), `exp/sin` entire (`d = inf`), `sqrt`/`log` branch points from the argument zeros; composition `g(f(x))` bounds `d` by the pre-image of the nearest singularity | **Taylor/Chebyshev-coefficient decay** of a probe expansion: geometric decay `rho**(-k)` gives `d ~ ln(rho)` scale; for `Samples`, decay of the cardinal/DCT-like coefficients of the interpolant; AAA poles of a low-degree fit give the nearest-pole estimate (Froissart-filtered) | sinc/trap (`d` in the law), Pade vs strip |
| **Singularity kind and location** | AST: `x**alpha`, `log`, `abs`, `sign`, `max`, `floor`, predicate breakpoints; callee summaries | **endpoint scan**: evaluate at `x = a + 2**(-j) (b-a)`, fit `f ~ c x**alpha` or `c ln x`; **interior scan**: sign changes of second differences; jump = discontinuity of order 0, kink = of order 1 | tanh-sinh vs Gauss, splitting at breakpoints |
| **Smoothness class** | AST: C^infinity (compositions of analytic functions on the domain), `abs` -> `BoundedVariation`, `x**alpha` -> `Holder alpha` | observed algebraic order `est_alg_p` of error vs `N` on nested grids; **wavelet-coefficient decay** per scale (`2**(-j(s+1/2))`) gives a Sobolev/Besov index | splines, wavelets, RBF smoothness |
| **Dimension `d`** | from the request | none | tensor rules `(N**d)` vs QMC/MC/sparse |
| **Oscillation `omega`** | AST: argument of `sin/cos/exp(i .)/J_nu` and its derivative bound (derivative GST) | zero-crossing density on a coarse grid; `omega ~ pi * (zeros per unit length)` | Levin/Filon vs plain quadrature, Talbot contour size (catalog leaf 2258: `M` grows like `t * |Im pole|`) |
| **Decay at infinity** | AST: `exp(-a x)`, `x**-p`; asymptotic order from the limits peer | log-log slope of `|f|` on a geometric grid | exp-sinh / sinh-sinh / Gauss-Laguerre / Hermite |
| **Noise level** | caller (`noise_delta`, `noise_known`); sample metadata | high-frequency energy of the sample sequence (differences of order `m` have variance `C(2m,m) sigma**2`); Donoho's median of finest-scale wavelet coefficients divided by `0.6745` | rule choice (discrepancy needs a *known* level; unknown level -> GCV/SURE with the edge guard, 7.9) |
| **Sample layout** | `FaLayout` from the data type; detect equispacing by constant spacing within `1e-12` relative | none | FFT-class methods need `Equispaced`; barycentric needs `Chebyshev*`; `Scattered` -> RBF/GP |
| **Conditioning** | none | `cond` of the collocation/Loewner/Hankel matrix from its (randomised) SVD | rung rejection (`IllConditioned`) |

**Strip-width through composition.** If `f` is analytic in a strip of half-width `d_f` and `g` maps the domain with `|g'| <= G` on it, `f(g(x))` is analytic in a strip of width at least `d_f / G` (Cauchy-Riemann scaling, a *sufficient* bound used only as a declared value with provenance `declared-probed`; the probe may refine it upward).

## 7.3 The decision table: features -> method -> stated error law

`FaErrorLaw.form` encodes each row's law; `N` is the number of function evaluations or degrees of freedom. **The law applies only if the row's hypotheses hold**; Stage E re-checks them by observation (law consistency check, 8.3). Constants quoted come from the catalog text of the cited leaves (ordinals in parentheses).

| # | Feature condition (target) | Method (catalog) | Error law (form) | Cost to reach `tol` (inverted law) | Best bound kind |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | Value, meromorphic/poles near the domain, samples or `f` evaluable on a contour; strip width small | **AAA** (179-190) / barycentric (P01.C05) | geometric when analytic near the domain (190: "empirically geometric", no theory) | `N ~ ln(1/tol) / ln(rho)`, flops `O(M m**3)` (185) | `Estimated` |
| 2 | Value from a power series, function meromorphic with `M` poles in `|z| < R` | **Pade `[L/M]`**, de Montessus convergence (11) | geometric in `L` | `L ~ ln(1/tol)/ln(R/\|z\|)` | `Estimated` (Rigorous only via row 3) |
| 3 | Value of a **Stieltjes function** (positive measure, Hankel determinants `> 0`) at real `z > 0` | **Pade `[n-1/n]`, `[n/n]`** bracket from opposite sides (14, 29) | enclosure `lower <= f(z) <= upper` | enclosure width for `ln(1+z)/z` at `z = 1`: `3.3e-2, 1.0e-3, 3.1e-5` for `n = 1, 2, 3` (about 33x per order, *checked*, 17.3); stop when `upper - lower <= tol` | **`Rigorous`** (`Stieltjes`, `MonotoneBracket`) |
| 4 | Value, algebraic branch points | **diagonal Pade / AAA**, poles on the Stahl cut (13, 231) | root-exponential `exp(-c sqrt n)` for `abs(x)`-type (Newman bounds, 124: `e**(-9 sqrt n)/2 <= E_n <= 3 e**(-sqrt n)`) | `n ~ (ln(1/tol)/c)**2` | `Estimated` |
| 5 | Value / quadrature / differentiation, **endpoint algebraic or logarithmic singularity**, analytic interior | **SE/DE-sinc, tanh-sinh** (744, 760, 769) | `exp(-c N / ln N)` (DE), `exp(-c sqrt N)` (SE) | `N ~ c' ln(1/tol) ln ln(1/tol)`; digits double when `h` halves (760) | `Estimated` (observed level differences) |
| 6 | Value / quadrature, **analytic in strip of half-width `d`, decays on `R`** | **sinc / trapezoid** (728, 748) | trapezoid `2 K / (exp(2 pi d / h) - 1)`; sinc `K / (2 pi d sinh(pi d/h))` | `h = 2 pi d / ln(2K/tol)`, `N = 2 L / h` | `Rigorous` only if `K = N(f,d)` is bounded by interval arithmetic on the strip edge (`BernsteinEllipse`/`Interval`), else `Estimated` |
| 7 | Quadrature, weight function recognised (Jacobi/Laguerre/Hermite/log) and smooth remainder | **Gauss-Christoffel** (1440-1449), Gauss-Kronrod pair for the estimate (1460) | `O(rho**(-2n))` for `f` analytic in the Bernstein ellipse (1814); exact to degree `2n-1` | `n ~ ln(1/tol) / (2 ln rho)` | `Estimated` (`G`-`K` difference); `Rigorous` with a bound on `f` in the ellipse (`BernsteinEllipse`) |
| 8 | Quadrature, **oscillatory with phase `g`, `g' != 0`**, non-trigonometric kernels (Bessel, Airy) | **Levin collocation / Bessel-Filon** (1702-1710) | Levin: cost independent of the frequency (1702); Bessel-Filon: `O(omega**(-1/2))` times the interpolation error, relative accuracy improving as `omega` grows (1710) | `N` independent of `omega` | `Estimated` |
| 9 | Quadrature, **PV / finite part** | product integration, Hunter/Piessens PV rules, DE-PV (1469-1475, 1434) | per rule | singularity subtraction | `Estimated` |
| 10 | Quadrature, **dimension `d >= 4`**, smooth, moderate tolerance | **RQMC / QMC** (1537, 1558, 1561) | `(ln N)**d / N` (Koksma-Hlawka, `V_HK(f) D*_N`); RQMC variance estimate from `m = 10..30` replications | `N ~ 1/tol` (unrandomised), `m` replications for the CI | `Probabilistic`/`Estimated`; `Rigorous` only with a computed `V_HK` **and** discrepancy (`LipschitzGrid`-class proofs are rare) |
| 11 | Quadrature, **expensive** `f`, smooth, `d` small to moderate | **Bayesian quadrature** (1490; variance 626) | minimax `O(n**(-s/d))` for `H**s` (1817); posterior variance `integral integral k - z^T K**(-1) z` | `n` from the prior smoothness | `Probabilistic` (conditional on the prior, 8.5) |
| 12 | Quadrature, **sharp interior maximum** of `exp(M phi)`, `M` large | **Laplace method / Watson** (1617-1630) | relative `O(1/M)` leading, `O(M**(-k))` after `k` corrections (1820) | `M >= M0` from the residual | `Estimated` |
| 13 | Quadrature, **many dimensions, low effective dimension** | **sparse grid / dimension-adaptive Smolyak** (1726-1733) | `O(N**(-r) (ln N)**((d-1)(r+1)))` for bounded mixed derivatives of order `r` (1727); negative weights flagged (1730) | node counts 1, 5, 13, 29, 65 for `d = 2` levels 1-5 (1729) | `Estimated` |
| 14 | Fit, **scattered data**, any dimension, smooth | **RBF / RKHS** (P03; Gaussian, Matern, Wendland) | Sobolev-type: `\|\|f - s\|\|_Linf <= C h**(tau - d/2) \|\|f\|\|_(H**tau)` (508); flat-limit conditioning (511) | fill distance `h` from `tol` | `Estimated` (a power-function bound needs the native-space norm of `f`, normally unknown: no rigorous claim) |
| 15 | Fit, **local features / edges / spikes / piecewise smooth** | **wavelets** with thresholding (P02.C05; universal threshold 401, SURE 404) | VisuShrink oracle inequality `(2 ln n + 1)(sigma**2 + sum min(theta_i**2, sigma**2))` (413) | `n` samples | `Estimated` |
| 16 | Fit, **piecewise smooth with known breakpoints**, local control | **B-splines / NURBS** (P06) | `O(h**(p+1))` for degree `p` on `C^(p+1)` pieces | `h = (tol/C)**(1/(p+1))` | `Rigorous` for spline interpolation error bound with a derivative bound (`LipschitzGrid`-class), else `Estimated` |
| 17 | Extrapolate/fit, **sum of exponentials** (decays, relaxation) | **Prony / matrix pencil / ESPRIT** (644-657, 666) | exact for `M` exponentials from `2M` equispaced samples (647); noise: SVD truncation | `2M` samples | `Estimated` |
| 18 | Inverse Laplace, `F(s)` analytic callable, singularities in `Re s < 0`, branch cut on the negative axis | **Talbot** (2254-2263) | geometric `3.9**(-N)` (optimised, 2291), `2.85**(-N)` parabolic (2292) | `N ~ ln(1/tol)/ln 3.9`; measured: fixed Talbot `M = 16 -> 3.3e-12` (2257) | `Estimated` |
| 19 | Inverse Laplace, **only real-axis `F` available** | **Gaver-Stehfest** (2237, 2271-2276) / **Gaver-Wynn-rho** (2277-2278) | algebraic-to-geometric; needs working precision about `0.6 N + digits` (2275); Stehfest double-precision optimum `N ~ 14` (2274) | `N` and **digits** returned as `FaAccuracyReq.digits` | `Estimated`; **guard**: oscillatory `f` -> GWR with multiprecision, never double Stehfest |
| 20 | Inverse Laplace, discontinuities or delays | Euler (Abate-Whitt) (2244-2245, 2294); delay shift before Talbot (2259) | Gibbs-level error at jumps | 27 evaluations for `1e-8` smooth | `Estimated` + `Gibbs` diagnostic |
| 21 | Inverse transform of **noisy or ill-posed data** | **regularised inversion** (P15): Tikhonov (2339), TV (P15.C03), WVD (2428-2429) | `O(delta**(2 mu/(2 mu + 1)))` under source condition (2347), saturating at `delta**(2/3)`; WVD minimax `n**(-2s/(2s + 2 nu + 1))`-class (442) | choose parameter by 7.9 | `Estimated`; `Probabilistic` with noise model |
| 22 | Derivative of a **black box**, smooth, real-analytic callee evaluable at complex points | **complex step / multicomplex** (P07.C05) | `O(h**2)` truncation, **no subtractive cancellation** (`h` may be `1e-200`; checked, 17.1) | 1 complex evaluation | `Estimated`; `Rigorous` never |
| 23 | Derivative, **scattered nodes** | **RBF-FD** (932-937), SPH/MLS (P07.C07-C08) | stencil size `n >= C m**d`, polynomial degree `m`, operator order `s`: `O(h**(m - s + 1))` (619) | stencil per node | `Estimated` |
| 24 | Derivative, **analytic strip, equispaced/mapped grid** | sinc / barycentric differentiation matrices (733-736, 1147-1148, 770) | exponential, same law as the value approximant; loses one power of `N` per derivative order (differentiation amplifies) | matrix apply | `Estimated` |
| 25 | Derivative of **noisy data** | regularised differentiation (Tikhonov on the integration operator, 7.9); GP derivative (1303) | ill-posed order 1 | see 7.9 | `Estimated`/`Probabilistic` |
| 26 | OperatorApply, kernel sum `N`-body | **FMM / treecode / H-matrix** (P09.C01-C04); NUFFT (P09.C06); FFTLog (P09.C07) | treecode `O(N log N)`, error `theta**(p+1)` (1879); FMM `O(N)` with expansion order `p` | `p ~ ln(1/tol)/ln(1/theta)` | `Estimated`; `Rigorous` when the multipole truncation bound is evaluated by interval arithmetic |
| 27 | Operator learning / Koopman | **DeepONet / FNO / EDMD** (P12) | error decomposition: encoding + approximation + generalisation (2141) | data volume | `Estimated` at best; `Probabilistic` with hold-out |

(The row numbers 1-27 are **rung-gate ids** used in plan trails and in the `trail` array of `FaPlan`.)

## 7.4 Value approximation and fitting (rungs 3-7)

- **Selection among rational, strip, kernel and spline methods.** The Stage C features give `d` (strip width), the singularity kind and the layout. Rational wins over polynomial-type strip rules when `d` is small relative to the domain (nearby poles) or when branch cuts are present: a rational approximant places poles *on* the cut (Stahl, leaf 231; *Branch cut capture*, 232), a strip rule cannot. If the domain is analytic with `d` large and the data are `Equispaced`/`Chebyshev`, the strip rules need the fewest evaluations.
- **AAA as the default black-box rational builder** (179-190): greedy support selection on a sample set `Z` (default 1000 points per unit of domain, geometrically refined near declared singularities), weights by the smallest singular vector of the Loewner matrix, termination at `tol * max|F|` (default `1e-13`) or `max_degree`. The **Froissart cleanup** (189) is mandatory: poles with relative residue below `1e-13` are removed by deleting the nearest support point and recomputing; the number removed is reported in `FaDiagnostics.doublets` and the `Froissart` flag is set.
- **Pade from coefficients.** The denominator linear system (1), the Hankel determinant criterion (2) and the SVD-robust variant (Gonnet-Guttel-Trefethen, 18) are selected by the conditioning probe: if the Hankel matrix has numerical rank below `M` the order is reduced (this is exactly the Froissart remedy, leaf 18) rather than a spurious pole pair being kept.
- **Endpoint-singular functions** (`x**alpha`, `ln x`, `1/sqrt(1 - x**2)`): SE-sinc or DE-sinc (744, 769) on a conformal map (739): the polynomial/Chebyshev family cannot reach exponential accuracy here, which is the reason this rung precedes `Smooth`.
- **Scattered data** take the Kernel rung: Gaussian/Matern/Wendland by the smoothness estimate (Sobolev exponent `tau` from the probe), shape parameter by cross-validation or the flat-limit-stable RBF-QR / contour-Pade variants (511, 589-590) when the collocation matrix is ill-conditioned (`IllConditioned` flag and condition estimate reported).
- **Piecewise targets** (kinks/jumps found in Stage C) are *reduced*: split at the breakpoints, approximate each piece on its own best rung, and join with the continuity stated in the reply (`C^0` only, unless the pieces are matched).

## 7.5 Differentiation by approximation (target `Derivative`)

1. **If the function has an `Ast` representation the derivative GST is asked first** (10.2): exact derivatives beat approximations, and automatic-differentiation chapters (P07.C03, C04, C21) are *semantics statements* the GST implements; the FAST does not duplicate them.
2. Otherwise the ladder (7.3 rows 22-25) selects: complex step for black boxes that can accept complex arguments (no cancellation, `h` as small as `1e-200` giving results accurate to rounding), differentiation matrices of the chosen approximant (row 24), RBF-FD / SPH / MLS for scattered or particle data, Fornberg finite-difference weights (P07.C16) for grids, regularised differentiation for noisy data.
3. **Differentiating an approximant loses accuracy** at a rate fixed by the family: one power of `N` per derivative order for global methods (sinc/spectral matrices have eigenvalues in `(-pi**2/h**2, 0)`, leaf 737, so the second-derivative operator's spectral radius grows like `N**2`), one power of `h` per order for splines. The reply's bound is therefore **always recomputed for the derivative**, never inherited from the function's bound, and is at most as strong a kind as the function's.

## 7.6 Integration by approximation (target `Integral`)

This section fixes what the IST delegates (IST 7.15, levels N2-N7): the IST sets the target and the regularity hints; the FAST **chooses the rule and owns the error bound**.

| IST regularity hint | FAST selection | Why |
| :--- | :--- | :--- |
| `smooth` finite | Gauss-Legendre/Kronrod (row 7) with `G`-`K` estimate, or tanh-sinh if the probe sees an endpoint branch | exponential for analytic integrands |
| `endpoint singular` | tanh-sinh / exp-sinh / sinh-sinh (row 5) | exponential despite algebraic or log endpoint singularity |
| `oscillatory` | Levin / Bessel-Filon (row 8); Ooura-Mori DE for pure sine/cosine tails (766) | cost independent of `omega` |
| `discontinuous` at known points | split, then per-piece rule | a Gauss rule across a jump converges algebraically |
| `periodic` | trapezoid (row 6): exponential in the strip width | spectral accuracy |
| semi-infinite / line with algebraic decay | exp-sinh / sinh-sinh, or Gauss-Laguerre/Hermite with weights recognised | double-exponential decay of nodes |
| `dim >= 4` | row 10 (RQMC), row 13 (sparse) if effective dimension is low, MC with stated seed otherwise | tensor rules cost `N**d` |

**Level reuse and stopping.** Nested rules (tanh-sinh halving `h`, Gauss-Kronrod, Clenshaw-Curtis, nested Smolyak) reuse all earlier nodes; the error estimate is the **difference of consecutive levels**, accepted only when it is below `tol` **and** the observed convergence matches the law (8.3 law-consistency check). Worked decision (*checked*, section 17.1): `integral(0..1) ln(x)/(1 + x) dx = -pi**2/12`: tanh-sinh errors `3.9e-2, 3.2e-5, 2.6e-11` at `h = 1, 1/2, 1/4` with `8, 15, 29` nodes; one 5-point Gauss-Legendre panel has error `2.1e-2`, 4 panels `5.3e-3`, 16 panels `1.3e-3` (the log endpoint singularity makes the Gauss error algebraic, about `1/N`).

## 7.7 Forward transforms and fast summation (targets `Transform`, `OperatorApply`)

- **Kernel sums** `u_i = sum_j w_j k(x_i, y_j)`: smooth far field -> FMM/treecode/H-matrix by dimension and kernel smoothness (P09.C01-C04: *Fast Multipole Is A Hierarchical Low Rank Statement*, leaf 1857); oscillatory kernels -> butterfly / Fourier integral operator rules (P09.C05); non-uniform Fourier -> NUFFT spreading kernels (P09.C06); Hankel/Mellin on a log grid -> FFTLog (P09.C07). Selection by the asymptotic smoothness of `k` (probe: numerical rank of off-diagonal blocks by randomised sketching) and by `N`: dense below `N ~ 2000`, tree/H-matrix above.
- **Transforms of functions** (Fourier/Laplace/Mellin/Hankel/Radon/Abel) that the transform engines cannot close are handed here as `Transform` requests: sampled data -> trapezoid with the aliasing check of 8.6; analytic strip -> sinc (756); exponential-sum or rational structure -> Pade/Prony (P04, P10); Radon/X-ray -> filtered back-projection or WVD (P11); Abel -> numerics of P14.C02.
- **Operator compression** (wavelet or H-matrix) reports `cond` of the compressed operator and the compression error as a separate `FaBound`.

## 7.8 Numerical inversion of Laplace and other transforms (target `Inverse`)

The selection is by **what is known about `F`** (catalog P13.C01 conditioning framework; P13.C06 comparison table):

| What is known | Method | Condition / guard (from the catalog `warn` leaves) |
| :--- | :--- | :--- |
| `F` analytic callable, singularities in the left half plane, possibly a branch cut on the negative axis | **Talbot** (fixed, optimised Weideman, parabolic, hyperbolic) | contour must enclose poles; poles of `F` in `Re s >= 0` or near the contour make it diverge (2262); delays `exp(-a s)` grow on the left (2259) -> shift first; oscillatory `f`: `M` grows like `t |Im pole|` (2258); the nodes scale like `N/t` (2260); precision needs `e**(0.4 M)` headroom for the real node (2261) |
| Only real `F(s)` samples | **Gaver-Wynn-rho** with multiprecision (about `2M` digits) preferred over **Stehfest** | Stehfest weights grow (`max|V_k|` = 858, 18730, 3.76e5, 8.0e6 for `N = 6, 8, 10, 12`, 2273); double precision optimum `N ~ 14` (2274); oscillatory `f` needs `digits ~ 0.6 N + target` (2275-2276) |
| `F` analytic in a half plane, `f` smooth | **Weeks / Laguerre** (2283-2289) | requires analyticity in the unit disc after the Mobius map; parameters `sigma, b` (2285) |
| `f` discontinuous | Bromwich trapezoid with Euler acceleration (2241-2245) | Gibbs-level error at jumps |
| Large/small `t` only | asymptotic / Tauberian (P23) | relative error orders stated per rule |
| `F(i omega)` measured with noise | regularised inversion (7.9) | Laplace inversion of noisy data is severely ill-posed |

*Checked* (section 17.4): `F(s) = 1/sqrt(s + 1)`, `t = 2`, exact `f = e**(-2)/sqrt(2 pi) = 0.053990966513`: fixed Talbot errors `8.5e-6, 1.1e-10, 1.3e-11` for `M = 8, 16, 32` (the last limited by round-off from the real-node factor), Stehfest `N = 12` error `1.6e-5`; for `F = 1/(s**2 + 1)`, `t = 5`: Talbot `M = 32` error `1.5e-12`, `M = 16` error `3.4e-8` (catalog 2258), **double-precision Stehfest `N = 12` returns `-0.56` against `sin 5 = -0.9589`** (error `0.40`): the selection table therefore forbids double Stehfest when the probe finds poles off the real axis. Inverse Mellin, Z, Hankel and Abel numerics (P14) follow the same by-what-is-known logic: Z via a circle contour (trapezoid, geometric), Mellin via a Bromwich-type line in the strip of analyticity, Hankel via Bessel-weighted quadrature (7.6 row 8).

## 7.9 Ill-posed inversion, noise and regularisation-parameter choice (rung 9)

**Detection of ill-posedness.** An `Inverse` or `Derivative`-of-data request over `MatrixFree`/matrix/`Samples` input gets the **discrete Picard diagnostic** (leaf 2334): the singular values `sigma_j`, the coefficients `|u_j^T b|` and their ratio; if the coefficients do not decay faster than `sigma_j` beyond the noise floor the data violate the Picard condition (2333) and **unregularised inversion is refused** (`E16112`, detail `ill_posed`). Noise-free exact data with `cond < 1/eps_machine` and no noise declared take the direct solver.

**Method choice** (P15.C03-C05 comparison table):

| Prior knowledge of the solution | Method | Leaves |
| :--- | :--- | :--- |
| smooth, `L2`/Sobolev penalty acceptable | **Tikhonov** `x_lambda = (A^T A + lambda I)**(-1) A^T y`; iterated Tikhonov to beat saturation | 2339, 2343 |
| truncated spectrum suits | **TSVD**; note instability for `k` above the noise level (2352: `k = 20` error 0.98) | P15.C01 |
| piecewise constant, edges | **Total variation** (Chambolle-Pock for tomography, 2114) | P15.C03, P11 |
| sparse in a wavelet/other dictionary; spatially inhomogeneous smoothness with a homogeneous operator | **Wavelet-vaguelette** thresholding (2428-2429), minimax rate (442) | P15.C04 |
| iterative / large-scale | **Landweber / CG with discrepancy stopping** (2350) | P15.C01, P22 |

**Parameter rule** (the catalog states which rules converge and which can fail):

1. **Noise level `delta` known (`noise_known = 1`)**: **Morozov discrepancy** (2349): choose `lambda` with `||A x_lambda - y_delta|| = tau delta`, `tau = 1.1` default (*tau > 1 fixed*); optimal order `O(delta**(2mu/(2mu+1)))` for `0 < mu <= 1/2`, extended by modified rules to `mu <= 1`. This is the **default** and the only rule the FAST uses to earn a *guaranteed-order* statement.
2. **Noise level unknown**: **GCV** (586, 859: `GCV(lambda) = n ||(I - H) y||**2 / (tr(I - H))**2`) or **SURE** for wavelet thresholds (404); **guard**: if the GCV minimum lies at the first or last grid value of the scanned range (`ParamEdge` diagnostic) the rule has failed (the minimiser has run to "no regularisation"), the result is *rejected* and the planner estimates the noise from the data (7.2) and falls to rule 1 with `noise_known = 0` flagged `Estimated`.
3. **L-curve** (2353): offered only as a *tie-breaking diagnostic*, never the sole rule: the catalog notes Hanke's non-convergence result and a measured loss against Morozov/GCV.
4. **Manual** `lambda`: used as given; the reply records `param_rule = 5`.

*Checked* (section 17.5): cumulative-integration operator, `n = 60`, `x(t) = cos(2 pi t)`, 1% relative noise (`delta = 8.72e-3`): unregularised relative error `0.138`; Morozov (`tau = 1.1`) selects `lambda = 1.45e-4` with relative error `0.0693` (best on the scan `0.0726` at `1e-4`); **GCV picked `lambda = 3.2e-12` at the edge of the scan range and gave `0.138`**, i.e. the edge guard above fired correctly.

**Reporting.** The reply's bound is `Estimated` with `FaDiagnostics.param_rule/param_value`; `Probabilistic` only when a noise *model* (Gaussian with stated variance) is supplied and the posterior covariance of the regularised solution is propagated.

## 7.10 Operator learning, Koopman and flows (rung 10)

Learned methods (P12, P16, P24.C02-C05) have **no a-priori rate the FAST can invert**: the catalog statements are decompositions (`total error <= encoding + approximation + generalisation`, leaf 2141) and universal-approximation existence theorems (2139, 2152, 2491-2492). The FAST therefore treats a learned approximant as a **black box with a hold-out certificate**: error = hold-out residual with its confidence interval; domain of validity = convex hull of the training inputs (extrapolation raises `E16114`); flow inversions carry the **round-trip monitor** `||F^-1(F(x)) - x||` (2497) and the layer-wise condition number (2533). Koopman/EDMD spectra are reported with the caveat of leaf 1299 (non-normal operators: pseudospectra, not eigenvalue accuracy). Bound kind: `Estimated` at best, `Probabilistic` when a hold-out sample of size `m` and a confidence are requested.

## 7.11 High dimension

Tensor-product rules cost `N**d` and are excluded above `d_tensor_max` (target 3). Ladder: **dimension-adaptive sparse grid** when the effective-dimension probe (ANOVA variances by Sobol-Saltelli sampling, leaf 1585) is low; **RQMC** (Halton/Sobol/lattice with random shifts or scrambling; `m` replications give an *unbiased* mean and a variance estimate, 1561); **Bayesian quadrature** when evaluations are expensive; **MC** with the seed stated as the last resort. *Checked* (section 17.6): `f(x) = prod_(i=1..6) 3 x_i**2` on `[0,1]**6` (exact `1`): Halton with Cranley-Patterson shifts, `N = 4096`, `m = 8`: mean `0.99860`, true error `1.4e-3`, estimated standard error `1.2e-2`; plain MC with the same `3.3e4` evaluations has theoretical standard error `3.2e-2`. The reported bound is `Probabilistic`/`Estimated`, **not** `Rigorous`, because `V_HK(f)` and the star discrepancy were not bounded.

## 7.12 Oscillation and decay

Oscillation changes the cost model: a plain panel rule needs `N ~ omega L / pi` points per unit; Levin/Filon-type methods need `N` independent of `omega` provided `g' != 0` on the interval (stationary points need special handling: split at them and use the stationary-phase asymptotics of P08.C07). For `Inverse` Laplace the number of Talbot nodes scales with `t |Im pole|` (leaf 2258). Decay at infinity chooses the semi-infinite rule: algebraic decay (`x**-p`) -> exp-sinh with the exponent `p` from the log-log slope; exponential decay -> Gauss-Laguerre when the weight is recognised; Gaussian decay -> Gauss-Hermite.

## 7.13 Rigor-capable methods (the set `RigorSet`)

When `acc.rigor = RigorousRequired` only these rows can return, each earning its named `FaProof` **after the engine verified the hypotheses** (never by assumption):

| Proof | Rows / methods | Hypothesis the engine must verify | What is bounded |
| :--- | :--- | :--- | :--- |
| `Stieltjes` + `MonotoneBracket` | row 3 | function given as `integral dmu(t)/(1 + z t)` with `mu` positive (symbolic structure), or all Hankel determinants of the moment sequence `> 0` (exact rational arithmetic) | enclosure `[lower, upper]` |
| `AlternatingTail` | series / Pade of alternating series (via the series peer) | terms decrease monotonically in modulus to 0 | `|R_N| <= a_(N+1)` |
| `CauchyEstimate` | residue/series coefficients | `max |f|` on a circle bounded by interval arithmetic | `|a_n| <= M r**(-n)` |
| `ChebTail` / `BernsteinEllipse` | Gauss/Chebyshev/Gauss-Christoffel and sinc/trapezoid tails | `|f|` bounded on the Bernstein ellipse `E_rho` or the strip edge by interval arithmetic of an `Ast` function | `O(rho**(-2n))` with the explicit constant |
| `LipschitzGrid` | spline interpolation, grid tail bounds | Lipschitz / derivative bound by the derivative GST + interval arithmetic | explicit grid error |
| `Interval` | any method whose evaluator is run in directed rounding with a verified enclosure of remainder terms | interval-capable evaluator | enclosure |

All other methods **cannot** return `Rigorous`; the engine's own observed level differences, hold-out residuals, posterior variances and RQMC replications are `Estimated` / `Probabilistic`.

---

## 7.14 Function-value kernels (target `Kernel`)

A request for the **value of a standard function at machine precision on a vector** (`FaTarget::Kernel`, PENDING CONVENTION; the callers are the emission backends of the derivative, integral and compilation engines, never an end user) is not an approximation problem for the strip, rational or kernel rungs: the function is known in closed form, the interval after range reduction is short and fixed, and the output is a recipe (reduction, polynomial or table, reconstruction, blends) with a measured ULP bound. It enters the ladder at a dedicated rung `Kernel` after `Table` (rung 1): the catalog row for the function supplies the reduction identity and the intervals, and the rung selects degree, table size and scheme from the features below. The recipe catalog is the part `FUNCTION-VALUE KERNELS` of `functional-approx.md`. (That catalog part was added after the computed counts of sections 3 to 5 and 19 were produced: the catalog has 2851 leaves in 25 parts, 71 more than the 2780 counted there; the counts elsewhere in this specification refer to the first 24 parts.)

**Features of a kernel request.** `FaKernelHints`: element type `ty` in `{f16, bf16, f32, f64}`; accuracy target `ulp` in `{0.5, 1, 3.5}` or an explicit relative tolerance `2**-p`; hardware flags `fma`, `rcp14`, `perm16` (in-register 16-entry permute), `perm32` (two-register permute), `gather`, `ER` (28-bit estimates); `lanes`; table budget `table_bytes`; reproducibility flag `bitwise`; the function and its derivative requirement (a derivative companion changes the class of the recipe, see below).

**Inversion of the error laws** (the cost rung inverts these, 9.2). For an entire kernel function on a reduced interval of half-width `a` the minimax relative error of degree `d` is `E_d = a**(d+1)/((d+1)! * 2**d)` (measured against Remez to 0.3 percent for `exp`, `a = ln2/2`, `d = 3..11`; to a factor 1.9 for odd targets such as `sin`); the degree is the least `d` with `E_d <= tol/safety`, where the safety margin covers the evaluation rounding. For a table of `N` equal segments with degree `d` per segment (Tang for `exp`, piecewise interpolation for `exp2`) the same law holds with `a = ln2/(2N)`, giving `N = (ln2/2) / ((d+1)! * 2**d * tol)**(1/(d+1))`; checked: `N=64, d=5` law 1.0945e-18 versus Remez 1.0945e-18. Halving the interval multiplies the error by `2**-(d+1)` (measured 63.8 for `d = 5`).

| # | Feature condition (target `Kernel`) | Recipe (catalog: FUNCTION-VALUE KERNELS) | Error law (form) | Cost to reach `tol` | Best bound kind |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 28 | `ty = bf16`, tol `2**-8`, no table budget | minimax polynomial in float32 after reduction: degree `exp` 2, `sin` 3, `cos` 2, `ln(1+r)` 3, `atan` on `[0, tan(pi/8)]` 3 | `E_d` above | 2-4 FMAs plus the reduction | `Estimated` (sampled ULP) |
| 29 | `ty = f16`, tol `2**-11`, `perm16` | 8 or 16 entry in-register table with one linear FMA: `2**x` chord error `2**-12.06` at `N = 16`, minimax-shifted line `2**-10.99` at `N = 8` and `2**-13.03` at `N = 16`; otherwise degree `exp` 3, `sin` 3, `cos` 4, `ln(1+r)` 4, `atan` 5 | `(h*ln2)**2/16` for the shifted line | 2 permutes and 1 FMA | `Estimated` |
| 30 | `ty` of 8 or 16 bits, input patterns enumerable, `table_bytes >= 2**bits` | **full table** (256 entries, or 65536 entries = 128 KiB), shrunk to the active range: float16 `exp` active on 38370 finite inputs, `tanh` on 35076 (`abs(x) < 4.5078`), sigmoid on 36946 (`abs(x) < 8.3203`); outside, a compare mask returns `0`, `inf` or `+-1` | exact | one gather per element | `Rigorous` (enumerated) |
| 31 | `ty = f32`, `ulp = 3.5`, `fma` | Cody-Waite reduction, minimax degree 5 (`exp` 2.54 ULP), Horner | `E_5` | 1 FMA fewer than row 32 | `Estimated` |
| 32 | `ty = f32`, `ulp = 1`, `fma` | minimax or constrained-minimax degree 6-7 (`exp` 0.88 and 0.77 ULP); reduction by 2 parts (`ln2`), 3 parts (`pi/2`, valid to `abs(x)` about 1.6e5), Payne-Hanek above (window about 73 guard bits for float32: relative error of the reduced argument `4.3e-5` at `W = 64`, `5.1e-10` at `W = 80`, `1.0e-14` at `W = 96` on the worst float32 inputs) | `E_d` plus rounding | 7-9 FMAs plus reduction | `Estimated` |
| 33 | `ty = f32`, `ulp = 0.5` | evaluate the row-32 recipe in float64 and round once (no mismatch against 50-digit rounding on 6000 inputs; double-rounding probability about `2**-29`) | `0.5 + 2**-29` ULP | float64 lanes: half the width | `Estimated` |
| 34 | `ty = f64`, `exp`-type, `table_bytes >= 512`, `gather` or scalar | **Tang**: `N = 64` with degree 5 (512 bytes) or `N = 128` with degree 4 (1 KiB), relative error `2**-53` reached (`7.6e-17` at `N=128, d=4`); degree 2 or 3 does **not** reach `2**-53` at `N = 64` (it needs `N = 32768` and `N = 1024`) | `(ln2/(2N))**(d+1)/((d+1)!*2**d)` | serial chain of `d` FMAs plus one dependent load | `Estimated` |
| 35 | `ty = f64`, no table, latency-bound | minimax degree 11 for `exp`, odd 13 for `sin`, even 12 for `cos`, 20 for `ln(1+r)`, 21 for `atan` on `[0, tan(pi/8)]` (39 on `[0, 1]`), Estrin or even/odd split; reduction by 2-3 stages with tails up to `k` about 1e6, Payne-Hanek beyond | `E_d` | depth `ceil(log2(d+1))` FMAs (degree 15: 16 cycles model against 60 for Horner) | `Estimated` |
| 36 | any `ty`, function in the cancellation families (`sinh`, `tanh`, `asinh`, `acosh`, `atanh`, `acos`, `acot`, `asec`, `log1p`, `expm1`, `softplus`, `logit`) | the stable form in the argument: `expm1`, `log1p`, `atan` forms; naive formula only above the measured switch points (`sinh` 0.247, `tanh` 0.239, `asinh` 0.516, `atanh` 0.454); the naive form is rejected otherwise (up to 1e3-1e7 ULP) | composition law: error of the stable form is the sum of component errors | 1 extra compare and blend | `Estimated` |
| 37 | reciprocal or reciprocal square root, `rcp14` available | estimate plus Newton: one residual step gives 0.56 ULP from `2**-14` (plain step 1.03), two steps from `1.5*2**-12` (1.34 ULP); `ER`: zero steps; NEON 8-bit: two steps | `e1 = e0**2` (reciprocal), `e1 = 0.75*e0**2 + 0.25*e0**3` (rsqrt) | 2-3 FMAs per step | `Rigorous` for the recurrence, `Estimated` for the final ULP |
| 38 | special function value (`erf`, `lgamma`, `digamma`, `J0`, `I0`) | regime split with masks: `erf` odd polynomial (minimax degree 5 in `x**2`, odd degree 11, for float32 on `[0, 1]`) plus exp tail, saturation at 3.9193; `lgamma`/`digamma` shift to `z0(K)` (3.73 and 4.03 for `K = 3`) then `K` terms; `J0` series below `x0 = 7.53` (float32) or 17.37 (float64) and the Hankel asymptotic above, with the sincos kernel; Gaussian by split argument (`2.4` ULP instead of `63` at `x` up to 9.3); beta and binomial in the log domain | Stirling error below the first omitted term (checked); `A&S 7.1.26`: abs `1.39e-7`, relative unbounded at 0 | per regime | `Estimated`; `Rigorous` for the Stirling and Hankel truncation bounds |
| 39 | derivative companion requested (target `Derivative` on a `Kernel`) | reuse of the value kernel's intermediates (joint `sincos`, `exp` value, Gaussian factor, shared shift, shared roots); the derivative of the value polynomial is rejected for `sin` and `log` (relative errors 2.9e-7 and 3.9e-7 against `2**-24`) | per companion table in the derivative engine 8.9 | 0-1 extra operations | `Estimated` |

**Selection rules.** (1) Types of 16 bits or fewer take rows 28-30 in that order of table budget; a full table is chosen whenever the active input count fits the budget. (2) `f32` takes row 31, 32 or 33 by the ULP target; a request for `0.5` ULP on lanes of full width is answered with row 33 flagged `HalfWidth`. (3) `f64` takes row 34 when a table of at least 512 bytes is allowed and gather or scalar loads are cheap, row 35 otherwise. (4) Rows 36 and 37 modify, never replace, the row chosen: a cancellation-family function uses its stable form inside the row's polynomial or reduction, and a division inside a rational or table kernel is replaced by row 37 when the target is `3.5` ULP or looser. (5) The coefficient set is fitted **with the structure the kernel uses**: constrained structures (`1 + r + r**2*P`, `r + r**3*P`, `1 - r**2/2 + r**4*P`) keep `exp(0) = 1` and slope 1 exact and cost accuracy only for `exp` (degree 7: constrained `1.08e-9`, free `4.0e-11`, 27 times; `sin` constrained `3.79e-9` against free `3.24e-9`); coefficients are fitted with the float32 rounding in the loop, since rounding the free minimax degree-7 `exp` coefficients to float32 raises the error from `4.0e-11` to `2.0e-9`; the weight is the relative one (absolute weighting costs a factor 1.4). (6) A kernel profile with `bitwise` fixes the association (Horner or Estrin) and the FMA pattern: fused versus unfused evaluation of the `exp` kernel differs on 28 percent of inputs and Estrin versus Horner on 34 percent, so the cache key of the approximant contains both choices.

**Certification.** The truncation part of a kernel error is `Rigorous` when the Remez error is checked by the equioscillation test (the minimax relative error alternates `+E, -E` at `d + 2` points, verified for `exp`, `d = 5`) and bounded on a refined grid with the derivative bound; the evaluation-rounding part is `Estimated` (sampled maximum ULP over 6000-20000 inputs plus the adversarial sets, a lower bound of the worst case, reported with the first input attaining it). A kernel whose measured maximum exceeds the class (a degree-7 Taylor `ln(1+r)`, a three-coefficient `atan` fitted at one point, a single-constant `ln 2`) fails Stage E with the diagnostic `KernelClassMissed` (PENDING CONVENTION) and the next row of the table is tried.

# 8. CERTIFICATION, ERROR KINDS & SOUNDNESS

## 8.1 The soundness rule

> **An estimated bound is never reported as rigorous.** `FaBound.kind == Rigorous` requires `FaBound.proof != None`, a proof whose hypotheses were **verified in this plan** (not declared by a caller, not read from a catalog statement alone), and the verification trail must be reproducible from the plan hash. Any component that cannot show this demotes the aggregate.

Enforcement points: (1) **construction**: only code paths of `RigorSet` (7.13) can write `kind = Rigorous`, through a single constructor `fa_bound_rigorous(proof, evidence)` that refuses a missing proof; (2) **composition** (8.2) takes the weakest kind; (3) **certification** re-runs the hypothesis checks and downgrades on any failure; (4) **peers** receive `bound.kind` and may use `Rigorous` only for their own rigorous claims; the peer-side flags (`err_is_rigorous`, `rigorous`, `tail_rigorous`, `Certified`) must be set **iff** `bound.kind == Rigorous` (10.1 adapters); (5) a request with `rigor = RigorousRequired` that cannot be satisfied returns `E16115`, **not** a downgraded estimate; (6) the tests of 18.4 inject a fake `Estimated` reply with `rigorous = 1` and require the receiving engine to reject it.

Bound kinds: **`Rigorous`** (a proved enclosure); **`Probabilistic`** (a statement `P(|error| <= abs_err) >= confidence` *conditional on a stated model*: RQMC replications, Gaussian-process posterior, noise model); **`Estimated`** (a-posteriori heuristic: successive-level difference, hold-out residual, `G`-`K` difference, law extrapolation); **`None`** (a value with no error information; allowed only for `Sample` targets and `Fallback` when the caller declared `bound_optional`).

## 8.2 Composition of bounds

| Combination | Value | Bound | Kind |
| :--- | :--- | :--- | :--- |
| `c * f` | `c * A` | `|c| * err` | same |
| `f + g` | `A + B` | `err_f + err_g` (norm-compatible) | `min(kind_f, kind_g)` |
| `f * g` | `A * B` | `|A| err_g + |B| err_f + err_f err_g` | `min` |
| composition `g(f(x))` | `G(F(x))` | `err_g + Lip_g * err_f` where `Lip_g` bound is itself rigorous or demotes | `min(kind, kind of Lip_g)` |
| derivative of approximant (7.5) | `A'` | **recomputed** for the derivative; at least `err * N**order` for global methods | `min(kind_f, Estimated)` unless the derivative law is proved |
| piecewise | per piece | `max` over pieces + joint error | `min` |
| refinement (`Reduced` sub-request) | combine | additive in the quantity | `min` |
| two independent methods agree | the better value | the **disagreement** (not the claimed errors), `Compared` stamp | `Estimated` (agreement does not prove) |

The kind order is `None < Estimated < Probabilistic < Rigorous` but `Probabilistic` and `Rigorous` are *incomparable in strength of guarantee*: composing them yields `Estimated` unless the caller accepts `ProbabilisticOk`, in which case the confidence is the product of the factors' confidences (union bound).

## 8.3 The verification / certification ladder (Stage E)

Run in order; each step may *confirm*, *demote* the kind, or *reject* (the rung is discarded and the selection ladder continues).

| Step | Check | Result |
| :-: | :--- | :--- |
| 1 | **Hypothesis check** of the used error law: re-evaluate the features at the final resolution (e.g. is the strip estimate still `>= d`?) | confirm or demote to `Estimated` with `NonAnalyticFound` |
| 2 | **Law-consistency check**: the last three levels of the refinement sequence must follow the stated law within a factor `law_slack` (target 4); otherwise `Stagnation` / `NoiseFloor` / `TruncationDominated` is raised | accept, demote, or reject |
| 3 | **A-posteriori residual**: evaluate `f - approximant` (or `A x - y` for inverse problems, or the defining equation of the transform) on an independent deterministic point set, avoiding the construction nodes; the maximum is an `Estimated` bound and a *lower bound on the true norm* | confirm, or reject if `> tol` |
| 4 | **Hold-out / cross-validation**: for `Samples`, withhold a fraction (target 10-20%) or `k = 5` folds; hold-out error replaces the training residual in the reported bound (training residual alone is never reported for fits) | `HeldOut` stamp |
| 5 | **Two-method comparison**: a second method of a *different family* (tanh-sinh vs Gauss-Kronrod; Talbot vs Gaver-Wynn-rho; AAA vs Pade; RBF vs GP) at the same tolerance; disagreement beyond `2 * tol` rejects both and escalates | `Compared` stamp |
| 6 | **Interval bound** where available (7.13): enclosure of the remainder by interval arithmetic or an exact-rational bracket (Stieltjes) | earns `Rigorous` + `Proven` |
| 7 | **Conditioning check**: `cond * eps_machine` vs `tol`; if larger, the achievable accuracy is `cond * eps_machine`, flagged `IllConditioned` and `NoiseFloor`, request escalated to higher precision (`digits`) or rejected | demote or `E16112` |
| 8 | **Aliasing check** (sampled data, transforms): fraction of energy in the top fifth of the spectrum; `alias_ratio > 1e-3` sets `Aliasing` and demotes | demote |
| 9 | **Validity domain** stamped on the approximant: convex hull of data, strip/contour used, extrapolation flag | enforced by `FA_GUARD` |

**Stamp ranking** (`FaStamp`): `Proven` (step 6) > `Compared` (5) > `HeldOut` (4) > `Residual` (3) > `Tabulated` (exact table hit) > `Unverified`. A stamp is **never upgraded** by consumers. Requests with `rigor = EstimatedOk` need at least `Residual`; fits require `HeldOut` unless the data are exact and the interpolation property is the goal.

## 8.4 Stamps and failure handling

A **stamp failure** (step 3 residual above tolerance, step 5 disagreement, step 2 inconsistent law) discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing works, the request ends in `E16113` (or `E16112` when the cause is the noise/conditioning floor), **never in a result with an unflagged weak bound**. Stamp checks are independent per result and run as parallel tasks. The five standard checks used by the worked examples (section 17) pass: tanh-sinh vs closed form `-pi**2/12`, Stieltjes bracket for `ln 2`, Talbot vs closed-form inverse, diagonal Pade modulus, Morozov regularisation vs known truth.

## 8.5 Probabilistic outputs

- **Bayesian quadrature / GP posterior**: the reply carries posterior mean and variance (`FaBound.kind = Probabilistic`, `confidence` from the Gaussian posterior); the variance formula is leaf 626, `var = integral integral k - z^T K**(-1) z`, which is the squared worst-case error of the optimal weights for the RKHS ball, so it is also an *`Estimated` worst-case-style number if the amplitude is fitted*. *Checked* (section 17.7): `integral(0..1) e**x dx = 1.718282`, Gaussian kernel with length scale `ell`, 5 equispaced nodes: `ell = 0.5` mean `1.719399`, error `1.1e-3`, posterior standard deviation with maximum-likelihood amplitude `9.3e-4` (error `1.2 sigma`); `ell = 1.0` mean `1.718344`, error `6.2e-5`, standard deviation `3.3e-5` (`1.9 sigma`); with the **unit-amplitude prior** the same standard deviations were `6.2e-4` and `1.3e-5` (error `1.8 sigma` and `4.9 sigma`): the posterior variance is only as trustworthy as the prior amplitude and length scale, so the engine *fits amplitude by marginal likelihood*, reports `Probabilistic` with `confidence = 0.95` using a `2 sigma` interval, and **never** upgrades it.
- **RQMC / MC replications**: `m` independent randomisations give an unbiased mean and a variance estimate (1561); the interval is `Probabilistic` conditional on the replication variance being representative; the seed is part of the reply.
- **Regularised solutions** with a Gaussian noise model: posterior covariance of `x_lambda`; otherwise `Estimated`.
- **Ensemble / dropout learned models**: predictive spread is `Probabilistic` only when calibrated on hold-out data (the calibration residual is reported); otherwise `Estimated`.

## 8.6 Diagnostics

| Diagnostic | Detected by | Action |
| :--- | :--- | :--- |
| **Froissart doublets** | pole-zero distance `< 1e-6` relative and residue `< 1e-13` (AAA/Pade); `O(eps**(1/(2n)))` coincidence (leaf 17) | remove (AAA cleanup 189) or reduce order (Pade remedy 18); count in `doublets` |
| **Ill-conditioning** | condition estimate of collocation / Hankel / Loewner / Vandermonde-type matrix; Stehfest weight growth (2273); flat-limit RBF (511) | switch to stable variant (RBF-QR, SVD-robust Pade), raise precision, or reject |
| **Aliasing** | spectral tail energy; sampling-rate vs `omega` (sampling theorem rules P05.C01; non-band-limited truncation + aliasing split, leaf 723) | demote, request denser sampling, or low-pass |
| **Runge phenomenon** | oscillation of an equispaced high-degree interpolant at the ends | switch layout to Chebyshev/Gauss or to splines |
| **Gibbs** | overshoot at discontinuities | split at the jump or use filtered/Euler variants |
| **Stagnation / noise floor** | error sequence stops decreasing at a level `>= cond * eps_machine` or `~ delta` | stop and report `NoiseFloor`, do not refine further |
| **Negative weights** | sparse grids (1730), some Nystrom/BQ weights | flag (stability of the rule, no positivity for variance reduction) |
| **Extrapolation** | query point outside the validity domain | `E16114` at evaluation, never a silent extrapolated value |
| **Cancellation** | catalog "avoid cancellation in `1 - x_k`" (761) | use the complementary form for nodes near endpoints |

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CACHING

## 9.1 Plan-level optimizations

- **Memoised request DAG**: results are cached by hash-cons id of `(function, domain, target, accuracy class, rigor, precision)` in `FaMemoCache`; a repeated sub-request is planned once.
- **Hoisting** of loop-invariant requests (4.4); **vectorisation** of a parametric request over loop iterations (one kernel over a parameter vector).
- **Shared approximants**: several requests (value, derivative, integral, inverse) over the *same* function share one approximant; the derivative and integral of an approximant are programs on its coefficient buffer, not new constructions (10.2, 10.3).
- **Dead request elimination**: unused results; zero-width domains; odd functions integrated over symmetric intervals.
- **Refinement reuse**: nested rules and incremental constructions (AAA support growth, adaptive wavelets, greedy RBF centres) keep earlier work when the tolerance is tightened later (the cache stores levels).

## 9.2 Cost model and method dispatch

The planner estimates, per candidate method, the expected cost to reach the tolerance **by inverting its error law** (`FaErrorLaw`) with the probe-fitted constants:

```
N_needed(law, tol):
    geometric C rho^-N              : N = ln(C/tol) / ln(rho)
    algebraic C N^-p                : N = (C/tol)^(1/p)
    root-exponential exp(-c sqrt N) : N = (ln(1/tol) / c)^2
    double-exponential exp(-c N/ln N): N = solve(c N / ln N = ln(1/tol))    (fixed point, 3 iterations)
    strip trapezoid 2 K/(exp(2 pi d/h)-1): h = 2 pi d / ln(1 + 2K/tol),  N = L/h
    Monte Carlo N^-1/2              : N = (sigma/tol)^2
    QMC (ln N)^d / N                : N = solve(...)
cost(candidate) = c_build(N) + P_pass * cost(rest) + c_certify
c_build(N): flops by family (AAA O(M m^3); RBF O(N^3) direct, O(N log N) with fast solvers; wavelet O(N); spline O(N); Gauss O(n^2) setup or table; FMM O(N p^d); Talbot O(M) complex evaluations of F)
```

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| cache hit with covering domain and accuracy | `Cache` | `O(1)` |
| exact table hit | `Table` | `O(1)` |
| smooth finite-interval integral, `tol >= 1e-8`, cheap evaluation | Gauss-Kronrod / tanh-sinh (rows 5, 7) | `~15-60` evaluations |
| evaluation cost `eval_cost` high (`FastFlag::Expensive`) | choose the method with the **fewest evaluations** even at higher build cost: Bayesian quadrature, GP surrogate, nested rules | evaluations dominate |
| many queries of one function (loop with `n_queries` large) | **approximant** (build once, evaluate cheaply) rather than per-query quadrature or inversion | amortisation: break-even `n_queries > c_build / (c_eval_direct - c_eval_approx)` |
| `rigor = RigorousRequired` | rows of `RigorSet` only, even if slower | soundness first |
| high dimension | row 10/13 by effective dimension | tensor cost `N**d` |
| noise present | `Regularised` or smoothing method; never interpolation of noisy data | interpolation amplifies noise |

**Memory and parallel lanes.** Memory model: AAA `O(M m)`; RBF dense `O(N**2)` (dense collocation matrix) so `N <= n_dense_max` (target 20 000), beyond that Nystrom/random features/compact support; wavelets `O(N)`; sparse grids by node count; H-matrices `O(k N log N)`. Parallelism: independent levels (`G`-`K` panels, Talbot nodes, RQMC replications, AAA sample evaluations, hold-out folds) are lane-parallel up to `max_lanes`; each lane owns a private cache of evaluations. **Default budgets** (*target*, not measurements): ladder 128 rung applications, probe 5% of `max_evals`, 24 refinement levels, 5 ms planning wall time per request on a worker lane (excluding evaluations of the user function), hand-off deadline 50 ms, `law_slack = 4`, `n_dense_max = 20000`. Exceeding the ladder, refinement or wall budget raises `E16117` and leaves `Fallback` available.

## 9.3 Caching of approximants per function, and invalidation

An **approximant is a first-class cached object** (`FaApproximant`) shared by every request over the same function.

- **Key**: `hash(function hash-cons id or data hash, domain (canonical), family, family parameters (degree/ N / h / shape parameter), precision, tree_sha, seed)`. The accuracy class is *not* in the key: an approximant built to `1e-12` satisfies every looser request over a covering domain (the cache stores the achieved bound), so `Cache` hits whenever `achieved <= requested` **and** `bound.kind >= requested kind` **and** the validity domain covers the request.
- **Levels**: L0 per-lane (no atomics), L1 shared sharded (wait-free reads, EBR reclamation); persistent L2 on disk keyed by the content hash (mmap, CRC32C) for expensive offline constructions (RBF solves, trained flows). `Unverified` results are never in L1/L2.
- **Parametric functions**: cache key includes the `$param` value (exact bits) or, when the family supports it, a *symbolic parameter slot* (e.g. rational approximants whose pole locations are re-solved cheaply).
- **Invalidation** (all exact, no timestamps):

| Event | Invalidated |
| :--- | :--- |
| function body edited (hash-cons id changes), black-box callee changed | approximants of that function, their derived plans and emitted code |
| `Data` buffer mutated or reloaded (content hash) | approximants built from it |
| `$param` value changed (for non-symbolic parametric entries) | the entries for the old value (retired lazily by EBR) |
| tree SHA change (catalog patched) | exactly the approximants whose `method_leaf` ordinals were retired (the patch lists them) |
| peer SHA change | plans that recorded that peer's rule ordinals (stale detection through `peer_tree_sha_lo`) |
| precision or seed policy change | approximants whose cost/seed key changed |
| unpure black box (no `pure` attribute) | **never cached**; re-probed per call |

- **Stale-while-revalidate**: a request may be answered from a stale approximant only if the caller sets `allow_stale`, the reply then carries the diagnostic `Stale`; default is to rebuild.
- **Differentiation of approximants** reuses the cache entry: the derivative plan is a program over the same coefficient buffer (`deriv_program`), so asking for `f'` after `f` costs no reconstruction (10.2).

## 9.4 CSE, canonicalization and rewrite hygiene

Hash-consed sub-functions are shared across requests. Before planning, the **simplifier** performs only function-preserving rewrites: constant folding, `x**1 -> x`, power combination, cancellation of common factors in rational functions (gcd, via the partial-fractions peer) and extraction of constant multipliers. Every rewrite is **region-aware** (cancelling a factor that removes a pole from the *formula* does not remove it from a numerically sampled function; the simplifier records a removable-singularity note and the probe is told the point is a hole of measure zero).

---

# 10. CROSS-ENGINE HAND-OFFS

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow one protocol (the same as the IST's `IstHandoff`):

```vetra
$struct: FastHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # FaPeer: 0 Deriv, 1 Integral, 2 Limits, 3 Series, 4 Sequences, 5 Residues, 6 PartialFractions, 7 Fourier, 8 Laplace, 9 Z, 10 Mellin, 11 Hankel, 12 Solve, 13 Matrix, 14 FactorExpand
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16118; 0: the rung is simply skipped
    u8  chain_depth;          # cycle guard (10.10)
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals. Peer files follow the `<catalog>-shadow-tree-engine.md` convention (**PENDING CONVENTION** until they are all adopted).

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Integral IST | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) |
| 2 | Limits | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md) |
| 3 | Series | [`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md) |
| 4 | Sequences | [`sequences-shadow-tree-engine.md`](../sequences/sequences-shadow-tree-engine.md) |
| 5 | Residues | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md) |
| 6 | Partial fractions | [`partial-fractions-shadow-tree-engine.md`](../partial-fractions/partial-fractions-shadow-tree-engine.md) |
| 7 | Fourier (+ inverse) | [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md) |
| 8 | Laplace (+ inverse) | [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md) |
| 9 | Z (+ inverse) | [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md) |
| 10 | Mellin | [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md) |
| 11 | Hankel | [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md) |

## 10.1 The unified request/reply every peer sends (`FaRequest` / `FaReply`)

The structures of section 3 are the **single typed interface**. The request states: the **target quantity** (`FaTarget`: value, derivative, integral, transform, inverse, fit, poles/residues, extrapolation, operator apply, sample selection); the **function representation** (`FaFunction.repr`: AST node, samples, black box, kernel, coefficients, moments, transform data, matrix-free operator, with `eval_cost`, `pure`, `deterministic`, `layout`); the **domain and singularity information** (`FaDomain`: kind, bounds, breakpoints already split at, declared singularities with their kind) and optional **feature hints** (`FaHints`: strip width, singularity, smoothness, decay, oscillation, noise level and whether it is trusted); the **required accuracy** (`FaAccuracyReq`: absolute/relative/mixed/digits, norm, **rigor wish**, confidence); the **cost budget** (`FaBudget`: evaluations, flops, bytes, wall time, lanes, degree, seed). The reply states: the **value or approximant object** (`result_kind`, `value`, `approximant` handle with its evaluator and derivative program); the **error bound with its kind** (`FaBound.kind` in `{None, Estimated, Probabilistic, Rigorous}` and, iff rigorous, the `proof`); the **method id** (`method_leaf` ordinal and the stable `method_pid`); **diagnostics** (Froissart doublets, conditioning, aliasing, noise floor, regularisation rule and value, `FaDiag` flags); the certification **stamp**; the actual cost; the producing **rung**.

**Rules of the protocol.** (1) The requester sets the *target and tolerance*, the FAST chooses the *method*; a requester that pins a method passes `method = "<catalog name>"` in `aux`/text and the FAST uses it (certification still runs). (2) `rigor` is a *wish*, never a claim: the reply's `bound.kind` is what holds. (3) A requester may use the reply's `bound.kind == Rigorous` for its own rigorous claims **only if** it also verifies the *hypotheses that are the requester's own* (e.g. the IST checks that the integrand it passed is the one it means). (4) Replies are pure functions of the request hash plus the tree SHAs, hence cacheable. (5) `status = 1` returns the best-effort result *and* the achieved bound, never silently.

**Adapters for the per-peer structs already written in the sibling engines.** Those documents are not modified; their structs are *views* of the unified request, and the FAST accepts them by conversion:

| Peer struct (peer document) | Converted to `FaRequest` | `FaReply` back-conversion |
| :--- | :--- | :--- |
| `QuadRequest` / `QuadReply` (IST 10.7, RST 10.7) | `target = Integral`; `bounds_kind` -> `domain.kind` (0 interval, 1 semi-infinite, 2 line, 3 box); `regularity` 0 smooth / 1 endpoint singular (`sing_kind = EndpointAlgebraic`) / 2 oscillatory (`omega = aux`) / 3 discontinuous at known points (`breakpoints`) / 4 periodic; `tol_abs, tol_rel`; `max_evals`; `seed`; `eval_cost_hint` -> `fn.eval_cost` | `estimate = value_re`; `error_estimate = bound.abs_err`; **`rigorous = (bound.kind == Rigorous)`**; `method_leaf`; `scheme_handle = approximant`; `evals` |
| `RatApproxRequest` / `RatApproxReply` (RST 10.7) | `target = PolesResidues`; `domain_kind` 0 interval / 1 disc / 2 contour samples -> `domain.kind`; `tol`; `degree_max` -> `budget.max_degree` | `poles`, `residues` from the pole-residue model (`result_kind = 3`); `max_err = bound.abs_err`; `froissart_flag = diag.flags & Froissart` |
| `PadeRequest` / `PadeReply` (series engine 10.7) | `target` by `want`: 0 coefficients -> `Fit`, 1 value -> `Value`, 2 bracketing pair -> `Value` with `rigor = RigorousRequired`; `fn.repr = Coefficients`; `(m, n)` in `aux`; `x` in `aux0/aux1` | `num/den` (coefficient set); `value`; `err_estimate = bound.abs_err`; **`rigorous = (bound.kind == Rigorous)`**; `stieltjes_verified = (bound.proof == Stieltjes)` |
| `ChebRequest` / `ChebReply` (series engine 10.7) | `target = Fit`, family fixed to the polynomial building block used inside Clenshaw-Curtis / Gauss / Chebyshev-Pade (catalog leaves 115, 1436, 1814: in scope **as a component**, not as a family the catalog is about); `degree_max` | `coeffs`, `degree`; `tail_bound = bound.abs_err`; `rigorous` iff `proof` in `{ChebTail, BernsteinEllipse}` |
| rigorous-enclosure request (limits engine, rung 17 N4) | `target = Value`/`Extrapolate`, `rigor = RigorousRequired` | `lower/upper` in `FaBound`; `err_is_rigorous = (kind == Rigorous)` |
| pole/residue verification inputs (PST 10.8) | the FAST *sends* `PoleResidueModel` as `FaReply.result_kind = 3` | the PST returns decomposition and `kappa`; no request back into the FAST for the same data |

| Requester | Typical target / representation | Typical accuracy and rigor | What it does with the reply |
| :--- | :--- | :--- | :--- |
| Integral (IST) | `Integral` over `Ast`/`BlackBox`, regularity hint | `tol_rel = 1e-10` as an independent check of a closed form, or the user tolerance | independent verification stamp (`Quadrature`); `err_bound` and `err_is_rigorous` copied from `bound` |
| Limits (LST) | `Extrapolate` over `Samples`/`Coefficients`; certified enclosures | `RigorousRequired` for certified intervals | interval of the limit; flag only if `Rigorous` |
| Series (SST) | `Fit` rational/Pade over `Coefficients`; `Value` of divergent series (Borel-Pade); Stieltjes bracketing | `RigorousRequired` for bracketing | evaluation region, convergence class, stamp `Certified` iff `Rigorous` |
| Sequences | `Extrapolate` (Shanks, Wynn epsilon/rho, Levin, Richardson, Prony fits of recurrences) | `EstimatedOk` | accelerated limit with a stated *estimated* error |
| Residues (RST) | `PolesResidues` of an opaque kernel; `Inverse` Laplace by Talbot; independent real quadrature | candidate poles verified by the RST | accepts candidates only, discards doublets |
| Partial fractions (PST) | the FAST supplies rational approximants; asks for decomposition | n/a | strip width, pole/residue form |
| Fourier / Laplace / Z / Mellin / Hankel (+ inverse) | `Transform` or `Inverse` over `TransformData`/`Ast`/`Samples` | `EstimatedOk` / digits | numeric table of values with bound and diagnostics; round-trip consistency |
| Derivative (GST) | `Derivative` of black boxes / approximants (10.2) | `EstimatedOk` | derivative plan with its own bound |

## 10.2 Derivative GST: differentiation of approximants, and the verification direction

**Direction 1 (the GST asks).** The GST treats `approximate(...)`/`fit(...)`/`ilt(...)` as a `Structural` node whose value is an **approximant handle**, and asks the FAST for the **derivative plan** of that node:

```vetra
$struct: ApproxGradPlan {
    u32 approximant;           # FaApproximant handle (the function)
    u32 deriv_program;         # evaluator of the derivative of the *approximant* (exact differentiation of the evaluator)
    u8  order;                 # derivative order provided
    FaBound bound;             # error of the approximant's derivative against the TRUE function's derivative (never inherited, 7.5, 8.2)
    FaDomain validity;
    u8  param_dependence;      # 0 none, 1 explicit (symbolic in $param via the evaluator), 2 implicit (linear solve: adjoint available), 3 none (non-differentiable construction: stop-gradient)
}
```

**The approximant's derivative gives the derivative plan**, by *differentiating the evaluator, not the construction*: barycentric rational -> the barycentric derivative formula; sinc/DE-sinc -> sinc differentiation matrices scaled by `1/psi'(t_k)` (770); RBF expansion -> sum of kernel derivatives (the radial-kernel derivative table P07.C02, which the matcher already holds); spline -> derivative spline (degree `p-1`); wavelet -> connection coefficients (P07.C09); exponential sum -> `sum c_j s_j e**(s_j t)`; learned model -> reverse-mode AD of the network (the GST's own rules). The *construction* (choice of nodes, AAA support, wavelet thresholding) is **not differentiated** (`param_dependence = 3`, a `stop-gradient` in GST terms) unless the construction is a linear solve in the parameter, in which case the **adjoint rule** (P07.C04 reverse-mode adjoint for linear solves, P16.C03 implicit differentiation) is used and `param_dependence = 2`. The GST receives the derivative evaluator as a normal node: it composes by the chain rule like any other.

**Error of the derivative.** The reply's bound for `A'` is *recomputed*: for global methods about `N**order` times the function's error (7.5); the kind is at most `Estimated`; the FAST also reports the *derivative's own conditioning* (`diag.cond`). Requests for a derivative **of noisy data** go through 7.9 (regularised differentiation), not through differentiating an interpolant (which amplifies noise).

**Direction 2 (the FAST asks).** (a) `g'` for the phase non-stationarity test of Levin/Filon and for the Cauchy-Riemann strip-width scaling (7.2); (b) Lipschitz and derivative bounds for the `LipschitzGrid` proof (the GST gives the derivative, interval arithmetic bounds it); (c) hypothesis checks needing `f'` / `f''` signs; (d) **verification of an approximant by its defining equation** where the function is the solution of an equation (e.g. residual `A x - y` of an inverse problem or `f' - rhs` of an ODE surrogate). Calls: `DerivRequest` / `DerivReply` / `VerifyRequest` / `VerifyReply` of the IST section 10.1 are reused unchanged.

## 10.3 Integral IST: the numeric back-end, and integrals of approximants

**The IST asks** (`QuadRequest` adapter, 10.1): the FAST owns the rule choice (7.6); the IST sets the target, the hints, and performs the *independent verification* (a second rule of a different family) of the estimate if it needs one. **The FAST asks the IST** for exact quantities that make a method cheaper: closed-form **kernel means** `integral k(x, x_i) dx` and `integral integral k` for Bayesian/kernel quadrature (for the Gaussian kernel: error functions, *checked* in 17.7), **modified moments** for Bessel-Filon and Levin (`integral x**k J_nu(omega x) dx`), and **antiderivatives of the approximant's basis functions** for the `integral_program` of a plan (spline antiderivative, sinc integration matrix `1/2 + Si(pi (j - k))/pi` (735), RBF kernel integrals, Pade -> partial fractions via the PST then logarithms/arctangents by the IST). When the IST also falls back to numeric for such a closed form, the answer is `Fallback` (no recursion; 10.10).

## 10.4 Limits engine

The LST sends `Extrapolate` requests for **limits that need numerical acceleration or certified enclosures** (richardson/Wynn rho for `x -> inf` limits of sampled functions; Shanks/Aitken for slowly converging sequences). The FAST returns the accelerated limit with kind `Estimated` (Wynn and Shanks give no a-priori bound), and `Rigorous` only for the cases of 7.13 (Stieltjes bracket, alternating tail). The FAST asks the LST for **asymptotic order** `f ~ c x**e` and the **decay at infinity** used to choose exp-sinh versus Gauss-Laguerre (7.2), reusing `LimitRequest/LimitReply` of the IST section 10.3.

## 10.5 Series and sequences engines

- **Series -> FAST**: Pade/Wynn of a power series, Borel-Pade continuation, Stieltjes bracketing, Chebyshev tails (adapters of 10.1). The FAST hands back `Value` with the stamp; the series engine owns **validity conditions** (the region where an approximant may be evaluated, the Stieltjes verification of the *series*) and its own stamp (`Certified` iff the reply is `Rigorous`).
- **FAST -> series**: Taylor/Laurent coefficients at an expansion point with the radius of convergence (`SeriesRequest/SeriesReply` of the IST section 10.4), used to feed Pade/Prony and to estimate strip width from the radius.
- **Sequences -> FAST**: `Extrapolate` of sequences `s_n` (epsilon, rho, Levin-type transforms, exponential-sum fits of recurrences); the sequences engine owns the sequence classification (monotone, alternating, logarithmic) and the FAST owns the choice of accelerator: logarithmically convergent sequences need Levin/rho, **not** Aitken (which is exact only for geometric tails; leaf 34).
- **FAST -> sequences**: recurrence structure of moment sequences (three-term recurrences give the Jacobi matrix, hence Gauss nodes, `Pade and Gauss Quadrature` leaf 29).

## 10.6 Residue engine

The RST sends `PolesResidues` requests (`RatApproxRequest` adapter) and `Inverse` Laplace requests through the contour (Talbot) plan; it keeps ownership of **verification of candidate poles** (winding/`T_N` test) and Froissart-doublet discarding (residues engine 10.7). The FAST asks the RST for **pole locations of a meromorphic `F(s)` or `f(z)`** when the function is an `Ast` (to place the Talbot contour so that it encloses them, to measure strip width, to bound `Re s` of singularities, leaf 2262) and for **residues** needed by the `Rigorous` partial-fraction route of a Pade approximant. A contour-integral matrix function `f(A) = (1/2 pi i) integral_C f(z)(z - A)**(-1) dz` evaluated by the trapezoid rule (leaf 227) is a FAST rational approximation whose nodes come from the same contour plan.

## 10.7 Partial-fractions engine

The FAST **constructs** rational approximants (Pade, continued-fraction convergents, AAA, Loewner, vector fitting, Newman/Zolotarev, Remez); the PST **decomposes** them into `S(x) + sum rho_k/(x - x_k)` (`PoleResidueModel`), flags doublets and reports `kappa` (PST 10.8). For AAA/barycentric input the residues are `n(p_k)/d'(p_k)` (leaf 188). The FAST asks the PST only for **denominator roots and gcd** of rational functions (strip width, removable singularities) and never receives PST-constructed approximants.

## 10.8 Transform engines (Fourier, Laplace, Z, Mellin, Hankel and their inverses)

Each transform engine owns its closed-form pair tables and strips of convergence; when its tables miss, it sends `Transform` / `Inverse` requests (`FaTransformKind`) with the function as `Ast`, `Samples` (a measured signal) or `TransformData` (a callable `F(s)`):

| Engine | Typical FAST method | What the FAST asks back |
| :--- | :--- | :--- |
| Laplace inverse | Talbot / Gaver-Wynn-rho / Stehfest / Euler / Weeks by what is known about `F` (7.8) | singularities of `F`, abscissa of convergence, presence of a delay factor, closed-form pairs for oracles |
| Fourier (+ inverse) | trapezoid with aliasing check; NUFFT for non-uniform samples; sinc (756); Ooura-Mori DE for pure oscillatory tails | strip of analyticity of the signal, decay class, closed-form oracle |
| Z (+ inverse) | circle-contour trapezoid (geometric); Prony for rational/exponential-sum sequences | radius of convergence, poles for contour radius |
| Mellin (+ inverse) | log-grid FFT-class transform (FFTLog, P09.C07); Bromwich-type line in the strip of analyticity | strip of analyticity `a < Re s < b` |
| Hankel | FFTLog / Hankel quadratures with Laguerre functions (1995) / Bessel-Filon (1710); Abel numerics (P14.C02) | order `nu`, decay class |

The **round-trip consistency check** is part of certification for inverse requests: the FAST may call the forward engine on the numerically inverted function and compare with the data (the forward/inverse pairs of the transform engines state the identity); a mismatch beyond `tol_roundtrip` rejects the result (`E16113`). Cycle guard: the FAST never asks a transform engine to approximate a transform that engine just sent (10.10).

## 10.9 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of a predicate / of `g'` | breakpoints for piecewise functions, stationary points of oscillator phases, singular points of `x**alpha` forms |
| Factor/expand engine | factorisation over `Q(params)` | denominators for strip-width estimation and class `R`, weight recognition (`(1-x)**a (1+x)**b`) |
| Matrix engine | SVD, condition number, eigenvalues, `det J` | conditioning diagnostics (7.2), Picard diagnostic (7.9), H-matrix ranks, flow Jacobians |
| Weights Update & Backpropagation engine ([`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)) | training of neural operators / flows / Koopman dictionaries | the FAST *consumes* trained models and certifies them; training is not owned here |

## 10.10 Cycle guard and layering

`request_id` chains carry `chain_depth`; the FAST never sends a peer a request with the same `(function hash-cons id, target, accuracy class)` as one already in the chain, and a peer's request back to the FAST for a quantity the FAST asked it for is answered by `Fallback` (generic adaptive rule) without further hand-off; depth cap 3. The FAST is a **leaf service**: its calls to peers are for *exact side information* (derivatives, kernel means, singularities), never for the same approximation.

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `fast_summary(def_id, typed_ast_hash, tree_sha)`. A callee used as a function to approximate is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; recursion iterates `depends_on_param` to a fixed point (monotone, finite lattice).
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's FAST, summary, plans, emitted code and the approximants built from it; editing a *signature* invalidates callers' summaries; a **tree epoch/SHA change** invalidates exactly the FASTs that used a changed leaf; a **peer SHA change** invalidates the plans that used that peer's rules (10).
- **Cache keys** include the tree SHA-256 and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one FAST per instantiation; rule programs are shared through the tree's hash-consing.
- **Stale numeric results**: a plan that depends on a seed, a tolerance or a precision records them; changing any invalidates only that plan.

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    data(C)    = union of {buffer fields read as sample sets}
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, depends_on_param, plan handles
    ClassFaSummary(C) = { methods: summary(m), param_slots: union, shared_approximants: those built from fields only }
for each $ppl P:
    stages = P.stage_list
    for each stage with a request: plan with the stage's own FAST; edges propagate validity domains and bound kinds only
```

A method whose function depends on a `$param` field and whose approximant is *symbolic in the parameter* (e.g. an exponential sum whose rates are parameters, a Pade whose coefficients are rational in the parameter) can be **differentiated through the evaluator** (10.2) instead of by finite differences. Classes with `energy`, `loss` or `kernel` methods build **one shared approximant** from the class fields and expose it to all methods (the cache entry is keyed by field contents, so an unchanged class costs nothing at the next call). Across a `$ppl`, **bound kinds compose by 8.2**: a stage that consumes an estimated value cannot publish a rigorous one.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `fast_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `fast_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `fast_probe` | `(request_id)` | matched function body, budget | no (parallel evaluations) |
| `fast_select` | `(request_id, features hash)` | probe | no |
| `fast_construct[k]` | `(request_id, method, level)` | selection; peer side information | no (levels nested; reuse) |
| `fast_handoff[e]` | `FastHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `fast_certify` | `(result_id)` | construction; independent evaluation points; second method | no |
| `fast_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `fast_plan` | `(def_id, request, tol, rigor, precision, seed, O)` | certified results | no |
| `fast_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Candidate methods of one request may run **speculatively in parallel** (a tanh-sinh and a Gauss-Kronrod ladder; Talbot and Gaver-Wynn-rho; AAA and Pade) when the cost model gives similar expected cost or when the certification ladder needs two methods anyway; the first **certified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their levels kept in the memo cache.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per tree SHA |
| Approximant cache insert | 1 atomic release store of an immutable entry | per approximant |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache` and a private L0 approximant cache and **evaluation cache** (evaluations of a pure user function at the same point are shared by all methods of one request: tanh-sinh levels, probes and the certification points reuse them). Compile-side work obeys the host engines' **background budget** (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16117` with `queue_full` detail). Hand-off tasks use their own bounded ring per peer.

## 12.4 Epoch-based reclamation

Plans and approximants are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan/approximant it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, tree patch, data reload or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs a **Tier-1 generic fallback** (adaptive Gauss-Kronrod, direct evaluation of the original function) while the plan builds; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `FA_*` opcode group (**PENDING CONVENTION**: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`; the allocation table of 1.3 gives this engine `0x0130..0x013F` in the extended `u16` space): `0x0130 FA_EVAL_APPROX`, `0x0131 FA_EVAL_BARY` (barycentric rational), `0x0132 FA_EVAL_KERNEL` (RBF/GP expansion), `0x0133 FA_EVAL_PW` (spline / wavelet synthesis), `0x0134 FA_QUAD_DE`, `0x0135 FA_QUAD_GAUSS` (Gauss-Christoffel / Kronrod), `0x0136 FA_QUAD_QMC`, `0x0137 FA_ILT_CONTOUR` (Talbot-type), `0x0138 FA_ILT_REAL` (Stehfest / Gaver-Wynn-rho), `0x0139 FA_REG_SOLVE`, `0x013A FA_DERIV_APPLY`, `0x013B FA_SAMPLE_POINTS`, `0x013C FA_ERR_READ`, `0x013D FA_GUARD` (validity domain), `0x013E FA_FASTSUM` (FMM / NUFFT / H-matrix apply), `0x013F FA_FALLBACK`.
- **Tier-2**: stencils for `FA_EVAL_BARY` (barycentric evaluation loop), `FA_QUAD_DE` (node/weight sweep), `FA_ILT_CONTOUR` (complex node sweep).
- **Tier-3**: evaluators enter the sea-of-nodes graph, so vectorisation, LICM and strength reduction apply; quadrature and inversion sweeps are vectorised across nodes and parameter vectors.
- **Deopt**: a guard on validity-domain membership (`FA_GUARD`) that fails raises `$deopt` to Tier-1, which evaluates the original function / the fallback; the plan is re-specialised (re-built on the larger domain) in the background.

## 12.6 Determinism

FAST node numbering is the AST id; region dense indices are assigned in post-order; sets are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); **speculative races** are decided by a fixed rule (strongest bound kind among certified results, then smallest achieved error, then fewest evaluations, then lowest `FaRung`, then hash-cons id), never by completion order; probe points, hold-out splits, RQMC shifts and Monte Carlo streams come from a **deterministic PRNG seeded by (node id, plan hash, request seed)**; reductions over lanes use a fixed tree order. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, EVALUATOR KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [point]) -> value` (evaluator of the approximant) or a value program; for `Fit` the evaluator handle with `bound` readable via `FA_ERR_READ` | validity guard (`FA_GUARD`) and error `E16114` on violation; `bound.kind` visible, never hidden |
| Derivative GST | `ApproxGradPlan` (10.2) | `bound` for the derivative stated separately |
| Integral IST / other peers | `FaReply` (10.1) | bound kind never upgraded; `rigorous` iff `kind == Rigorous` |
| Transform engines | tables of values with `bound` and diagnostics; approximant for repeated evaluation | round-trip check available |
| `$std::advmath` numerics (quad, interp, ilt, regularisation solvers) | schemes (nodes + weights), approximants, sample sets with quality measure | seed, `err_bound`, `bound.kind`, method id |
| Weights Update & Backpropagation engine | certified approximants of activations/kernels where requested; derivative programs | stop-gradient flag for the construction |
| Documentation / query tooling | the selection trail (`--emit=fa-trace`) | deterministic order |

## 13.2 VIR `fa.*` group (PENDING CONVENTION)

`fa.eval_approx`, `fa.eval_bary`, `fa.eval_kernel`, `fa.eval_pw`, `fa.quad_de`, `fa.quad_gauss`, `fa.quad_qmc`, `fa.ilt_contour`, `fa.ilt_real`, `fa.reg_solve`, `fa.deriv_apply`, `fa.sample_points`, `fa.err_read`, `fa.guard`, `fa.fastsum`, `fa.fallback`. These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*` and the IST's `integ.*` groups.

---

# 14. PUBLIC API (`$std::tree::functional_approx::shadow`)

```vetra
at $env:$path::$default <- "std.tree.functional_approx" get { "FunctionalApproxTree", "RuleRef", "FunctionalApproxEmitter", "ErrorModel", "ApproxEpochGuard", "ExprDag" }

$struct: FastConfig {
    $field: u32 max_region_nodes;          # safety cap, default 4_194_304
    $field: u32 inline_budget;             # callee inline threshold (VIR cost units)
    $field: u16 ladder_budget;             # rung applications per request (default 128, target)
    $field: u8  refine_budget;             # refinement levels per rung (default 24)
    $field: u8  probe_budget_pct;          # probe share of max_evals (default 5)
    $field: f32 law_slack;                 # accepted deviation from the stated error law (default 4.0)
    $field: u8  holdout_pct;               # hold-out fraction for fits (default 15)
    $field: f64 tau_discrepancy;           # Morozov tau (default 1.1)
    $field: u8  strict;                    # 1 = hypothesis uncertainty is an error (E16114), not a demotion
    $field: u8  allow_fallback;            # generic adaptive rule when no method applies
    $field: u8  allow_unverified;          # 1 = publish Unverified results (flagged, never cached in L1)
    $field: u8  allow_stale;               # 1 = answer from a stale approximant while rebuilding
    $field: u8  bound_optional;            # 1 = a None bound is allowed for Sample targets
    $field: u8  d_tensor_max;              # largest dimension for tensor rules (default 3)
    $field: u32 n_dense_max;               # largest dense kernel system (default 20_000)
    $field: u32 lanes_pow2;                # 2^k matching lanes
    $field: u32 max_eval_text_bytes;       # $eval text cap
}

$cls: "FastRuleAutomaton" {                # compiled RegexSet of transitions
    $static $method: "compile"(&FunctionalApproxTree tree, &RegexLimits limits) -> $handle[Result[$own FastRuleAutomaton, FastMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];                                                                                # RegexSet.matches
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "FunctionalApproxShadowTree" {       # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[FastNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"features_of"($self_ref, u32 request_node) -> &FaFeatures;
    $mtd:"summary"($self_ref) -> &FunctionFaSummary;
}

$cls: "FastBuilder" {
    $static $method: "new"(&FunctionalApproxTree tree, &FastRuleAutomaton automaton, FastConfig cfg) -> FastBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[FunctionalApproxShadowTree, FaError]];       # stages A-B
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[FunctionalApproxShadowTree, FaError]];             # regex lexer path
}

$cls: "FastProber" {                       # stage C
    $static $method: "new"(FastConfig cfg) -> FastProber;
    $async $mtd:"probe"($self_ref, &FunctionalApproxShadowTree fast, u32 request_node, &FaHints hints, u64 seed, u64 tc) -> $handle[Result[FaFeatures, FaError]];
}

$cls: "FastPlanner" {                      # stages D-E
    $static $method: "new"(&FunctionalApproxTree tree, &FastPeers peers) -> FastPlanner;
    $async $mtd:"plan"($self_ref, &FunctionalApproxShadowTree fast, u32 request_node, FaAccuracyReq acc, FaBudget budget, u64 tc) -> $handle[Result[FaPlan, FaError]];
    $async $mtd:"serve"($self_ref, &FaRequest req) -> $handle[Result[FaReply, FaError]];                    # peer-engine entry point (10.1)
}

$struct: FastPeers {                       # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle integral; $field: $handle limits; $field: $handle series; $field: $handle sequences;
    $field: $handle residue; $field: $handle partial_fractions; $field: $handle transform; $field: $handle solve; $field: $handle matrix;
}

$cls: "FastEmitter" {
    $static $method: "new"(&FunctionalApproxEmitter emitter) -> FastEmitter;
    $async $mtd:"emit_vir"($self_ref, &FaPlan plan, u64 tc) -> $handle[Result[$buf[u8], FaError]];                         # fa.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &FaPlan plan, u64 tc) -> $handle[Result[$buf[u8], FaError]];                    # Tier-1 FA_* ops
    $async $mtd:"emit_kernels"($self_ref, &FaPlan plan, u64 tc) -> $handle[Result[$arr[u32], FaError]];                    # Tier-2/3 kernel ids
}

$cls: "FastAsyncService" {                 # query-cached async front
    $static $method: "start"(&FunctionalApproxTree tree, FastPeers peers, FastConfig cfg) -> FastAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionFaSummary, FaError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, FaAccuracyReq acc, FaBudget budget, u64 tc) -> $handle[Result[FaPlan, FaError]];
    $async $mtd:"serve"($self_ref, &FaRequest req) -> $handle[Result[FaReply, FaError]];                                    # called by every peer engine
    $async $mtd:"eval_plan"($self_ref, &str expr_text, FaAccuracyReq acc, u64 tc) -> $handle[Result[FaPlan, FaError]];       # $eval path, canonical-hash cached
    $async $mtd:"deriv_plan"($self_ref, u32 request_node, u32 wrt, u8 order, u64 tc) -> $handle[Result[ApproxGradPlan, FaError]];   # called by the derivative GST
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                 # EBR-retire old plans and approximants
    $mtd:"pin"($self_ref, u64 plan_hash) -> FaPlanGuard;                                                                     # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> FastStats;
}

$cls: "FaPlanGuard" {                      # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &FaPlan;
}

$struct: FastStats { u64 functions; u64 requests; u64 phf_hits; u64 regex_candidates; u64 regex_verified; u64 handoffs; u64 handoff_timeouts;
                     u64 probes; u64 approximants_built; u64 cache_hits; u64 certify_rejects; u64 rigorous_issued; u64 estimated_issued; u64 probabilistic_issued; u64 fallbacks; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `fast_request_lifecycle_fsm`

```vetra
$struct: $state_fast_unseen        { $id: 0; u64 def_id; }
$struct: $state_fast_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_fast_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_fast_probing       { $id: 3; u32 requests; u32 evals_used; }
$struct: $state_fast_selecting     { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_fast_awaiting      { $id: 5; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_fast_building      { $id: 6; u32 method_leaf; u8 level; u32 n_dof; }
$struct: $state_fast_certifying    { $id: 7; u32 result_id; u8 step; }
$struct: $state_fast_planned       { $id: 8; u32 n_results; u64 cost_estimate; }
$struct: $state_fast_emitted       { $id: 9; u64 plan_hash; }
$struct: $state_fast_stale         { $id: 10; u64 old_plan_hash; u32 pins; }
$struct: $state_fast_failed        { $id: 11; str error_code; u32 node; }

$stmac: ($name <- "fast_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_fast_unseen;

    $transition: ($from <- &$state_fast_unseen,      $to <- &$state_fast_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_fast_classifying; }
    $transition: ($from <- &$state_fast_classifying, $to <- &$state_fast_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_fast_matching; }
    $transition: ($from <- &$state_fast_matching,    $to <- &$state_fast_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_fast_matching; }
    $transition: ($from <- &$state_fast_matching,    $to <- &$state_fast_probing,     $guard <- (all_levels_matched == true))     { $current_state <- &$state_fast_probing; }
    $transition: ($from <- &$state_fast_probing,     $to <- &$state_fast_selecting,   $guard <- (features_ready == true))         { $current_state <- &$state_fast_selecting; }
    $transition: ($from <- &$state_fast_selecting,   $to <- &$state_fast_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_fast_awaiting; }
    $transition: ($from <- &$state_fast_awaiting,    $to <- &$state_fast_selecting,   $guard <- (reply_or_deadline == true))      { $current_state <- &$state_fast_selecting; }
    $transition: ($from <- &$state_fast_selecting,   $to <- &$state_fast_building,    $guard <- (candidate_selected == true))     { $current_state <- &$state_fast_building; }
    $transition: ($from <- &$state_fast_building,    $to <- &$state_fast_building,    $guard <- (level_refined == true))          { $current_state <- &$state_fast_building; }
    $transition: ($from <- &$state_fast_building,    $to <- &$state_fast_certifying,  $guard <- (tolerance_met_or_floor == true)) { $current_state <- &$state_fast_certifying; }
    $transition: ($from <- &$state_fast_certifying,  $to <- &$state_fast_selecting,   $guard <- (certify_rejected == true))       { $current_state <- &$state_fast_selecting; }
    $transition: ($from <- &$state_fast_certifying,  $to <- &$state_fast_planned,     $guard <- (all_results_certified == true))  { $current_state <- &$state_fast_planned; }
    $transition: ($from <- &$state_fast_selecting,   $to <- &$state_fast_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_fast_failed; }
    $transition: ($from <- &$state_fast_planned,     $to <- &$state_fast_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_fast_emitted; }
    $transition: ($from <- &$state_fast_emitted,     $to <- &$state_fast_stale,       $guard <- (source_rule_data_or_peer_changed == true)) { $current_state <- &$state_fast_stale; }
    $transition: ($from <- &$state_fast_stale,       $to <- &$state_fast_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_fast_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors `E8341..E8348` ([`functional-approx-tree-container.md`](./functional-approx-tree-container.md) section 13: `ApproxRuleNotFound` E8341, `ApproxOutsideValidity` E8342, `ApproxCatalogCorruptError` E8348) are *tree-lookup* errors and are carried unchanged inside `FaError` details; regex `E9290..E9299` (carried inside `FastMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails. The FAST's own errors use the assigned block **`E16111..E16118`**; the range `E16119..E16199` is **left unused** for later FAST extensions.

> **PENDING CONVENTION**: `FaError` -> `E16111..E16118` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16111..E16118")
$enum: FaError : u16 {
    FaNoMethod,              # E16111: no catalog method applies (ladder exhausted, no fallback allowed), or Opaque black box without @approx_rule / pure annotation, or a pinned method whose hypotheses fail
    FaToleranceUnreachable,  # E16112: tolerance cannot be met within the noise floor, the conditioning floor (cond * eps_machine) or the precision/budget; ill-posed data without an admissible regularisation (detail: ill_posed, noise_floor, cond)
    FaCertifyFailed,         # E16113: every candidate failed certification (residual, hold-out, two-method disagreement, round-trip mismatch, law inconsistency)
    FaOutsideValidity,       # E16114: approximant evaluated outside its validity domain (extrapolation), or a hypothesis could not be established in strict mode
    FaRigorUnavailable,      # E16115: rigorous bound requested but no RigorSet method applies / its hypotheses were not verified; never silently downgraded
    FaTextError,             # E16116: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    FaBudgetExceeded,        # E16117: ladder, refinement, evaluation, wall-time, memory or build-queue backpressure budget exceeded (best-effort result available when allow_fallback)
    FaHandoffFailed          # E16118: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: FaErrorDetail { u32 code; str error_id; u32 node; u8 rung; u8 bound_kind_reached; f64 achieved_abs_err; str message; }   # rung = FaRung (255 = n/a); the best bound reached is reported even on failure
$struct: FastMatchError { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }                                 # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| Black box with no pure annotation requested to be cached / approximated, no applicable method | `E16111` |
| Pinned `ilt_stehfest` on an oscillatory `F` in double precision (hypothesis fails) | `E16111` (detail: pinned method outside its stated hypotheses) unless the pin carries `force` |
| Noisy data, `tol` below the estimated noise level | `E16112` (`noise_floor`) with the best regularised result attached |
| Hankel/Loewner/collocation system with `cond * eps_machine > tol` and no higher precision allowed | `E16112` (`cond`) |
| Unregularised inversion of ill-posed data (Picard violated) | `E16112` (`ill_posed`) |
| Residual above tolerance, or two methods disagree beyond `2 tol`, or round trip mismatch | `E16113`; candidate discarded, ladder continues first |
| Evaluation point outside the validity domain at run time (`FA_GUARD`) | `E16114` |
| `strict` and a hypothesis (strip width, positivity, `noise_known`) cannot be shown | `E16114` at plan time |
| `rigor = RigorousRequired` and no `RigorSet` method verified | `E16115` (the estimated result is *not* returned as rigorous; it can be requested again with `EstimatedOk`) |
| `$eval` text too long / un-lexable | `E16116` |
| 128 rung applications or 24 refinement levels used without a certified result | `E16117` (fallback still available) |
| Mandatory peer call (e.g. kernel mean for a required BQ) timed out | `E16118` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { FaTarget, FaTransformKind, FaReprKind, FaLayout, FaSingKind, FaSmooth, FaDecay, FaAccuracy, FaNorm, FaRigorWish, FaBoundKind, FaProof, FaRung,
               FaStampKind, FaDiag, FastMatchSource, FastNodeKind, FastFlag, FaError },
    $struct: { FaFunction, FaDomain, FaAccuracyReq, FaBudget, FaHints, FaRequest, FaBound, FaDiagnostics, FaStamp, FaReply, FastNodeHot, FastNodeCold, FaFeatures,
               FaErrorLaw, FaApproximant, FaPlan, FunctionFaSummary, FastConfig, FastStats, FastHandoff, ApproxGradPlan, FaErrorDetail, FastMatchError, FastPeers,
               $state_fast_unseen, $state_fast_classifying, $state_fast_matching, $state_fast_probing, $state_fast_selecting, $state_fast_awaiting,
               $state_fast_building, $state_fast_certifying, $state_fast_planned, $state_fast_emitted, $state_fast_stale, $state_fast_failed },
    $obj:    { FastRuleAutomaton, FunctionalApproxShadowTree, FastBuilder, FastProber, FastPlanner, FastEmitter, FastAsyncService, FaPlanGuard },
    $stmac:  { fast_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (tanh-sinh with 8-115 nodes, composite 5-point Gauss-Legendre, series reference values, complex-step and central differences, exact-rational Pade solves, fixed Talbot with complex arithmetic, Gaver-Stehfest, Cholesky Tikhonov, Halton with Cranley-Patterson shifts, Gaussian-process quadrature); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — a class with `$param` and black-box methods: endpoint-singular integral (DE) and a derivative by complex step

```vetra
$cls: "SingularKernel" {
    $field: $param[float64] a;                                                    # decay rate, a > 0

    $mtd:"moment"($self_ref) -> f64 { $ret integrate(sqrt(x) * log(x) * exp(-self.a * x), x, 0.0, 1.0); }   # no closed-form leaf: IST hands off a QuadRequest
    $mtd:"slope"($self_ref, f64 x0) -> f64 { $ret diff(blackbox_f, x0); }          # blackbox_f(x) = exp(x) / (1 + x**2), pure, not inlined (foreign/opaque)
}
```

| id | request / flat line | class | rung / method | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `pow/2 V Chalf` -> `Ae`; `call:log/1 V` -> `Ae`; `mul/2 Ae Ae`; `neg/1`,`mul/2 W V` -> `L`; `call:exp/1 L` -> `X`; `mul/2 Fsing X` | endpoint-algebraic times decaying analytic | row 5: **tanh-sinh** (leaf 758-761) | `RegexFusion` + `Probe` (endpoint scan: `f ~ c x**(1/2) ln x`) | `Compared` |
| 2 | request `moment`: `req:integral/3 Rast Dfin Aabs Xest`, `a` is a `Parameter` | — | probe confirms `sing_kind = EndpointAlgebraic` at `x = 0`, analytic elsewhere; Gauss-Legendre rejected by the law (algebraic) | — | — |
| 3 | request `slope`: `Rbox` black box, `pure`, real-analytic | `B` | row 22: **complex step** (P07.C05), `h = 1e-20` | `Probe` | `Residual` |

Plan for `moment` at `a = 2` (*reference value by the termwise series `sum_k (-a)**k/k! * (-1/(k + 3/2)**2)` = `-0.238881193800`*): tanh-sinh levels `h = 1, 1/2, 1/4, 1/8` have errors `3.3e-2, 1.6e-5, 8.1e-11` and `< 1e-16` with `8, 15, 29, 58` nodes (nested: each level reuses the previous nodes); level differences are `3.3e-2, 1.6e-5, 8.1e-11`: the plan accepts `h = 1/8` for `tol = 1e-10` with estimated error `8.1e-11` (the observed difference to the previous level, `Estimated`, law-consistent: digits double as `h` halves, catalog 760). **Rejected alternative** (cost model, 7.3 row 7): composite 5-point Gauss-Legendre needs `20, 80, 320` evaluations for errors `4.5e-4, 6.9e-5, 1.0e-5` (algebraic, about `N**(-1.4)`), i.e. it cannot reach `1e-10`; the law-consistency check would have flagged `Stagnation`-style algebraic behaviour. Result: `value = -0.238881193800`, `bound = {Estimated, abs 8.1e-11}`, `method_leaf = 758`, `evals = 58`, stamp `Compared` after a second method (series from the series peer) agrees to `1e-15`.

Plan for `slope`: at `x0 = 1.5`, exact derivative `e**x (1 + x**2 - 2x)/(1 + x**2)**2 = 0.106075480955`; **complex step** gives `0.1060754809547472` (error `1.1e-16`, one complex evaluation, no subtractive cancellation); central difference `h = 1e-5` error `2.1e-13`; forward difference `h = 1e-8` error `7.8e-10`. The plan stores `h = 1e-20`, bound `Estimated` (`O(h**2) = 1e-40` truncation plus rounding), stamp `Residual` against the central difference. The black box must be a real-analytic pure function (checked by the attribute and a complex-input probe); otherwise the rung `Passes` and the ladder falls to Fornberg weights.

## 17.2 Example B — composite recognition: series + epsilon fused to Pade, then a rigorous Stieltjes bracket

Request: value of `ln(2)` from the series of `f(z) = ln(1 + z)/z = sum_k (-1)**k z**k/(k + 1)` at `z = 1` (a slowly convergent alternating series), `rigor = RigorousRequired`, `tol = 1e-4`. Flat lines: `Q` (coefficient sequence from the series peer), `call:wynn/3 Q C1 Cn` -> `Fwynn`; the **fusion** `Fwynn` verifies "power series at the expansion point" -> **`K(Wynn Epsilon Pade Link)`** (leaf 22): `eps_(2k)^(n) = [n+k/k](z)`.

*Checked* (Aitken = `eps_2`, leaf 34, on `exp` partial sums at `z = 1`): `s_2, s_3, s_4 = 2.5, 2.666667, 2.708333`; `A(s_2) = s_2 - (Delta s_2)**2/Delta**2 s_2 = 2.722222`, equal to the catalog `[3/1]` of `exp`: `(1 + 3z/4 + z**2/4 + z**3/24)/(1 - z/4) = 2.041667/0.75 = 2.722222`; the true `e = 2.718282`.

**Rigor.** `f` is a Stieltjes function (`f(z) = integral(0..1) dt/(1 + z t)`, positive measure with finite moments, structure recognised from the coefficients `(-1)**k/(k+1)`; the Hankel determinants are `> 0` in exact rationals), so by catalog leaf 14 the `[n-1/n]` and `[n/n]` approximants approach `f(z)`, `z > 0`, from opposite sides. Exact-rational Pade solves of `f` at `z = 1` (the true `ln 2 = 0.693147181`):

| approximant | value | side | error |
| :--- | ---: | :--- | ---: |
| `[0/1]` | 0.666666667 | lower | -2.65e-2 |
| `[1/1]` | 0.700000000 | upper | +6.85e-3 |
| `[1/2]` | 0.692307692 | lower | -8.39e-4 |
| `[2/2]` | 0.693333333 | upper | +1.86e-4 |
| `[2/3]` | 0.693121693 | lower | -2.55e-5 |
| `[3/3]` | 0.693152455 | upper | +5.27e-6 |

The enclosure width shrinks `3.3e-2, 1.0e-3, 3.1e-5` (about 33x per order). The plan stops at `n = 3`: `lower = 0.693121693`, `upper = 0.693152455`, `value = 0.693137074` (midpoint), `bound = {Rigorous, proof = Stieltjes + MonotoneBracket, abs = 1.54e-5}` (the true error of the midpoint is `1.0e-5`, inside). The stamp is `Proven`: the hypotheses (positivity of Hankel determinants) were verified **in exact rational arithmetic in this plan**; a floating-point Hankel solve would have set `Estimated`. The same request with the series replaced by noisy coefficients cannot earn the proof (the moments are no longer exact): the reply drops to `Estimated` with a `Froissart` check.

## 17.3 Example C — equality marker and the failing-marker case (diagonal Pade of the exponential)

`pade(exp, 2, 2)` for a stiff time stepper produces `call:pade/2 C2 =`: the `=` marker is **true** (the second order equals the first), selecting the **diagonal Pade leaf** `[M/M]` of `exp` (rule `exp(z) diagonal modulus`: `|[M/M](i y)| = 1`) rather than the generic `[L/M]` row. The hand-written regex `^call:pade/2 C[0-9]+ =$` has no back-reference; the verify step confirms hash-cons equality of the two operands.

*Checked*: `[2/2] = (12 + 6z + z**2)/(12 - 6z + z**2)`; `exp(z) - [2/2](z) = 1.5359e-8` at `z = 0.1` against `z**5/720 = 1.3889e-8` (ratio `1.11`, the `O(z**6)` correction), and `5.44e-7` at `z = 0.2` against `4.44e-7`. On the imaginary axis `|[2/2](i y)| = 1.000000` for `y = 1.3, 10, 100`: the all-pass property holds, so the diagonal is **A-acceptable** (Ehle: `L <= M <= L + 2`).

**Failing marker.** `pade(exp, 3, 2)` gives `call:pade/2 C3 C2`: the marker is **false**, the diagonal leaf is not a candidate, and the generic `[3/2] = (60 + 36z + 9z**2 + z**3)/(60 - 24z + 3z**2)` row is used with its `warn` consequence: `M < L`, so the rule `L <= M <= L + 2` fails and the approximant is **not** A-acceptable. *Checked*: `|[3/2](i y)| = 1.000605, 3.1114, 33.308` for `y = 1.3, 10, 100`, i.e. it grows without bound: the plan adds the diagnostic note `not A-acceptable` and refuses to use `[3/2]` as a stiff-stability function (`E16111` if the caller pinned it for an implicit stepper, `strict`). A second use of the marker is on **request lines**: two requests `req:integral/3 ... =` with hash-cons-equal function *and* accuracy class share one approximant (9.3); a function differing by one constant fails the marker and gets its own.

## 17.4 Example D — `$eval` text through the regex lexer: inverse Laplace by Talbot, and the guard against double-precision Stehfest

```vetra
$async $fn:"repl_ilt"(&FastAsyncService svc, u64 tc) -> Result[FaPlan, FaError] {
    $var: $handle[Result[FaPlan, FaError]] h <- svc.eval_plan("approx ilt(1/sqrt(s+1), t=2, tol=1e-10, estimated)", FaAccuracyReq{ tol_abs: 1.0e-10, rigor: FaRigorWish::EstimatedOk }, tc);
    $ret $await h;                                  # lex -> parse -> match -> probe -> select -> certify, cached by canonical token hash
}
```

Tokens: `approx KEYWORD`, `ilt KEYWORD`, `( OP`, `1 NUMBER`, `/ OP`, `sqrt IDENT`, ..., `t IDENT`, `= OP`, `2 NUMBER`, `tol IDENT`, `= OP`, `1e-10 NUMBER`, `estimated KEYWORD`. The Pratt parser yields `req:inverse/3 Rtd Dsemi Aabs Xest`; the probe finds a **branch point at `s = -1`** (so the cut lies on the negative axis, in the left half plane: singularities all in `Re s < 0`), no delay factor, no oscillation -> row 18: **fixed Talbot** (catalog 2254-2263; the cut is wrapped geometrically, 2263). Law: geometric. *Checked*, exact `f(2) = e**(-2)/sqrt(2 pi) = 0.053990966513`: errors `1.9e-8, 1.1e-10, 4.1e-13` for `M = 12, 16, 20`; the successive differences are `1.9e-8` and `1.1e-10`; the plan stops at `M = 20` (estimated error from the difference to `M = 24`: `5.0e-13`, true `4.1e-13`) because beyond that the real-node term `e**(0.4 M)` (catalog 2261) raises the round-off floor (`9e-13` at `M = 24`, `6.2e-12` at `M = 28`, `1.3e-11` at `M = 32`): the engine **stops refining at the first level meeting `tol`** and sets the `NoiseFloor` diagnostic when the next level is worse. Reply: `value = 0.0539909665136`, `bound = {Estimated, abs 5e-13}`, stamp `Compared` once the second method (Gaver-Wynn-rho in extended precision) agrees; the check in this spec was made against the closed form.

*Hypothesis guard.* For `F = 1/(s**2 + 1)`, `t = 5` (poles `+-i`), the probe finds poles off the real axis, so double-precision **Gaver-Stehfest is not admissible** (row 19): *checked*, `N = 12` returns `-0.5600` against `sin 5 = -0.9589` (error `0.40`), while fixed Talbot `M = 32` has error `1.5e-12` and `M = 16` `3.4e-8` (catalog 2258 states error `3.4e-8` for `M = 16`). A pinned `ilt_stehfest` on that input raises `E16111` ("method outside its stated hypotheses") unless forced.

## 17.5 Example E — noisy data: Morozov regularisation, and the GCV edge guard

Request: recover `x(t) = cos(2 pi t)` from noisy cumulative integrals (the numerical differentiation of noisy data as the inverse of the integration operator): `A` the `60 x 60` lower-triangular integration matrix on `[0, 1]`, `y_delta = A x + noise`, noise `1%` of `||A x||` (`delta = 8.72e-3`, **known**: `noise_known = 1`).

| `lambda` | residual `||A x_lambda - y_delta||` | relative error |
| ---: | ---: | ---: |
| `1e-14` (unregularised) | `1.1e-12` | `0.1383` |
| `1e-6` | `1.1e-4` | `0.1366` |
| `1e-5` | `1.0e-3` | `0.1235` |
| `1e-4` | `7.2e-3` | `0.0726` |
| `1e-3` | `4.4e-2` | `0.1448` |
| `1e-2` | `0.245` | `0.4205` |
| **Morozov**, `tau = 1.1`: `lambda = 1.45e-4` | `9.59e-3` (`= 1.1 delta`) | **`0.0693`** |

Plan: the discrete Picard diagnostic (leaf 2334) is expected to show the coefficients levelling off at the noise level (design behaviour, not measured here), so unregularised inversion is refused for `tol = 0.05` (`E16112 ill_posed` if no regulariser were allowed); **rule 1** (7.9) with `noise_known = 1` bisects `log lambda` until the residual equals `tau delta` -> `lambda = 1.45e-4`, relative error `0.0693`, half the unregularised error and close to the best value on the scan. The reply is `Estimated` with `param_rule = 1 (discrepancy)`, `param_value = 1.45e-4`, and the cost: a Cholesky factorisation per bisection step.

*Guard.* The same data with **GCV** gives its minimum at `lambda = 3.2e-12` (the lower edge of the scanned range) and relative error `0.138`: the minimiser has run to *no regularisation*, so the engine sets `ParamEdge`, **rejects** the GCV choice, estimates the noise level from the data (second differences, 7.2) and falls back to rule 1 flagged `noise_known = 0`. The catalog's own worked example (leaves 2351-2353: Morozov `0.133`, GCV `0.133`, L-curve `0.203`) shows the L-curve is the least reliable, which is why it is only a diagnostic.

## 17.6 Example F — high dimension: RQMC with an estimated, not rigorous, bound

Request: `integral over [0,1]**6 of prod_(i=1..6) 3 x_i**2 dx` (exact `1`), `tol_rel = 1e-2`, `rigor = ProbabilisticOk`, `confidence = 0.95`, `max_evals = 40000`. Features: `dim = 6 > d_tensor_max = 3`, smooth, effective dimension 6 (all variables matter equally, so a sparse grid is not preferred) -> row 10: **randomised QMC**.

*Checked*: Halton points in the first six primes, `N = 4096` points, `m = 8` independent Cranley-Patterson random shifts: mean `0.99860`, true error `-1.4e-3`, estimated standard error `sd/sqrt(m) = 1.2e-2`; plain Monte Carlo with the same `32768` evaluations has theoretical standard error `sqrt(((9/5)**6 - 1)/32768) = 3.2e-2` (empirical `1.7e-2` over 8 batches). The reply is `Probabilistic` with a `2 sigma` interval `abs = 2.4e-2`, `confidence = 0.95`, seed recorded. **It is not `Rigorous`**: Koksma-Hlawka (leaf 1537) would need the Hardy-Krause variation `V_HK(f)` and the star discrepancy of the point set, neither of which was bounded here, and `m = 8` replications is below the catalog's recommended 10-30 (leaf 1561): the engine therefore continues to `m = 9` replications (36 864 evaluations, inside the 40 000 budget; `m = 10` would need 40 960) before publishing, and the figures above are those of the first `m = 8` stage. A caller requiring `RigorousRequired` gets `E16115` for this request (the `RigorSet` has no method for a general 6-D integrand).

## 17.7 Example G — Bayesian quadrature: probabilistic output and calibration

Request: `integral(0..1) e**x dx = 1.718282` from five equispaced evaluations (`x = 0, 1/4, 1/2, 3/4, 1`), `rigor = ProbabilisticOk`, expensive integrand (`Expensive` flag). Row 11: **Bayesian quadrature** with a Gaussian kernel `k(x, y) = exp(-(x - y)**2/(2 ell**2))`; kernel means `z_i = integral k(x, x_i) dx = ell sqrt(pi/2) [erf((1 - x_i)/(ell sqrt 2)) + erf(x_i/(ell sqrt 2))]` and `integral integral k = 2 [ell sqrt(pi/2) erf(1/(ell sqrt 2)) - ell**2 (1 - e**(-1/(2 ell**2)))]` are closed forms obtained from the IST (10.3; the double integral was checked against a `400 x 400` midpoint sum: `0.572040` vs `0.572040`, `0.763956` vs `0.763957`, `0.924310` vs `0.924311` for `ell = 0.3, 0.5, 1.0`).

| `ell` | BQ mean | error | posterior sd, unit amplitude | posterior sd, fitted amplitude | error in sd (fitted) |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0.3 | 1.727313 | `+9.0e-3` | `7.2e-3` | (not fitted) | — |
| 0.5 | 1.719399 | `+1.1e-3` | `6.2e-4` | `9.3e-4` | `1.2` |
| 1.0 | 1.718344 | `+6.2e-5` | `1.3e-5` | `3.3e-5` | `1.9` |

The posterior variance `integral integral k - z^T K**(-1) z` (leaf 626) with **unit amplitude** under-reports the error (by up to `4.9` sd at `ell = 1`); with the amplitude set by maximum likelihood (`s**2 = f^T K**(-1) f / n` = `2.27` and `6.59`) the errors are within `2` sd. The engine therefore fits the amplitude, selects `ell` by marginal likelihood, reports `Probabilistic` with `confidence = 0.95` from a `2 sigma` interval, and states in `FaDiagnostics` that the interval is **conditional on the prior**; it is *never* promoted to `Rigorous` and is demoted to `Estimated` if the hold-out check (leave-one-out residual vs predictive sd) shows miscalibration beyond a factor `2`.

## 17.8 Example H — the strip law: a bound that is tight and can be rigorous

`integral(-inf..inf) dx/(1 + x**2) = pi` by the trapezoid rule `h sum_k f(k h)` (row 6). `f` has poles `+-i`, so the strip half-width is `d = 1` and the catalog law (leaf 748) `|E| <= 2 K/(exp(2 pi d/h) - 1)` holds with `K = N(f, d)`: here the line integral of `|f|` gives `K = pi`. *Checked*: the exact sum is `pi coth(pi/h)`, so the error is `2 pi/(exp(2 pi/h) - 1)` **exactly**: `1.1755e-2` at `h = 1` (direct sum `1.17554413e-2`, formula `1.17554413e-2`), `2.19117e-5` at `h = 1/2`, `7.6413e-11` at `h = 1/4` (the law's constant `K = pi` is attained: the bound is tight). The plan picks `h = 2 pi d/ln(1 + 2K/tol)`; for `tol = 1e-8` that is `h = 0.3101`, `N` nodes over the effective support. Because the integrand is an `Ast` and `K` can be computed **exactly** (`pi`, or enclosed by interval arithmetic of the antiderivative `atan`), the bound earns `proof = Interval` and is reported `Rigorous`; had `f` been a black box, `K` would be unknown and the same law would be reported `Estimated` (observed level differences), exactly the distinction of the soundness rule.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16117` (region cap) |
| Stage B match | `O(region)` PHF probes + `O(F)` regex lines (`F` = fusion-trigger nodes), levelised | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16111`, `FastMatchError` |
| Stage C probe | `O(probe_budget)` function evaluations + `O(s)` solve calls | feature record | per request, lane-parallel evaluations | `E16117` |
| Stage D select & build | `O(ladder_budget)` rung applications; construction cost by family (AAA `O(M m**3)`, RBF dense `O(N**3)`, wavelet `O(N)`, DE `O(N)` evaluations, Talbot `O(M)`, regularised `O(n**3)` per parameter value) | approximant buffers (cache) | tasks per request, speculative races | `E16111`, `E16117`, `E16118` |
| Stage E certify | `O(n_check)` evaluations + one second method | stamp record | per result | `E16113`, `E16115` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16116` |
| Plan / approximant lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SciPy `quad`/`interp` (QUADPACK) | mpmath (`quad`, `invertlaplace`) | Chebfun / AAA | Mathematica `NIntegrate`/numeric inverse transforms | **Vetra FAST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Method choice by function features | fixed routines, user picks | tanh-sinh / Gauss-Legendre, user picks | polynomial and rational, adaptive | internal heuristics | **feature probe -> decision table with stated error laws (7)** |
| Rational / branch-cut approximation | none | none | AAA, Pade | limited | **AAA/Pade/Stieltjes with Froissart control (7.4)** |
| Error kind | estimate only | estimate only | estimate | estimate | **`Rigorous`/`Probabilistic`/`Estimated`/`None` with named proofs (8.1)** |
| Inverse Laplace | none | Talbot / Stehfest / de Hoog, user picks | none | fixed method | **selected by what is known about `F`, hypothesis guards (7.8)** |
| Ill-posed data | none | none | none | none | **Tikhonov/TV/WVD with parameter-rule guards (7.9)** |
| High dimension | `nquad` nested | none | none | MC/QMC options | **RQMC/sparse/BQ by effective dimension (7.11)** |
| Caching of approximants / planning | none | none | per-object | none | **query-cached, EBR plans, shared by all requests (9.3)** |
| Peer engines (derivative, integral, series, residue, transforms) | none | none | none | internal | **one typed request/reply (10.1)** |

## 18.3 Edge cases & invariants

1. **An estimated bound is never reported as rigorous** (8.1); the only constructor of `Rigorous` demands a proof tag; composition takes the weakest kind.
2. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion (the node still reaches the selection ladder).
3. **An approximant is not a function**: it carries a validity domain; evaluation outside it is `E16114`, never a silent extrapolation (the original function remains the fallback).
4. **Interpolating noisy data is forbidden** (it amplifies noise); noisy data take smoothing or regularised rungs.
5. **The derivative of an approximant has its own, weaker bound**; it is never inherited from the function's bound.
6. **Hold-out error, not training residual, is reported for fits.**
7. **Agreement of two methods does not prove correctness**; it demotes nothing and promotes nothing (`Compared` stamp, bound = disagreement, kind `Estimated`).
8. **Parameter rules with known failure modes** (GCV at the scan edge, L-curve without convergence, Stehfest in double precision on oscillatory `f`, Talbot on delays and right-half-plane singularities) are *guarded*, not trusted.
9. **Stop refining at the noise/round-off floor**; report `NoiseFloor`.
10. **Rigorous requests are restricted to `RigorSet` rows**; if none applies the answer is `E16115`, not an estimate.
11. **Impure black boxes are never cached**; pure ones need an attribute or an interpretation proof.
12. **Exact engines go first**: closed-form derivative/integral/transform hand-offs precede numeric methods (6.1 step 7).
13. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer rows are usable.
14. **Hot reload / REPL redefinition / data reload** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog coverage** | each of the 2780 leaves resolves by id; each of the 141 table-derived pattern leaves has a generated test line resolving to it; each `warn` leaf (88) has at least one hypothesis-check test that fails the corresponding method on a counter-example input |
| **Error-law fidelity** | for every row of 7.3 a benchmark function satisfying the hypotheses reproduces the stated law within `law_slack` (tanh-sinh `exp(-cN/ln N)`, trapezoid strip law exactly, Talbot geometric, Gauss `rho**(-2n)`, RBF Sobolev rate, QMC rate) |
| **Soundness (kind inflation)** | inject an `Estimated` reply with `rigorous = 1` to each peer adapter; the peer must reject; `fa_bound_rigorous` with no proof must fail to compile/run; `RigorousRequired` with no `RigorSet` method returns `E16115` |
| **Stieltjes / bracket** | the `[n-1/n]`/`[n/n]` pairs enclose `ln 2` and other Stieltjes functions at all tested `z > 0`; a non-Stieltjes function (Hankel determinant sign violation) is refused the proof |
| **Differentiation of approximants** | derivative programs of barycentric / sinc / spline / RBF / exponential-sum approximants equal central differences of the evaluators; the reported derivative bound dominates the observed error |
| **Inverse Laplace** | benchmark table of P19.C01 (measured errors) reproduced; Talbot/GWR/Stehfest/Euler/Weeks choice per condition; `erfc(1/(2 sqrt t))` from `exp(-sqrt s)/s` (`M = 16`: `4.6e-13` observed); delays and oscillatory inputs trigger the guards |
| **Ill-posed data** | discrepancy principle attains the rate under a source condition on synthetic problems; GCV edge guard fires on the 17.5 data; unregularised inversion refused |
| **Froissart / conditioning** | AAA and Pade on noisy data: doublets detected and removed; Hankel/Loewner `cond` diagnostics match SVD; ill-conditioned RBF triggers RBF-QR or rejection |
| **High dimension** | RQMC `m` replications give an interval covering the true value at the stated confidence on a benchmark set (calibration test); sparse grid node counts equal the catalog (1, 5, 13, 29, 65 for `d = 2`) |
| **Probabilistic outputs** | BQ posterior calibration on the 17.7 family: demotion to `Estimated` when miscalibrated beyond factor 2 |
| **Caching and invalidation** | equal functions share one approximant; a looser request hits a tighter cache entry; an edit/data change/tree patch/peer SHA change invalidates exactly the dependents; impure callee never cached |
| **Hand-offs** | each peer request/reply round trip is deterministic; a missed deadline skips an optional rung and raises `E16118` for a mandatory one; adapters of 10.1 are lossless on the shared fields |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly |
| **Async ordering** | results independent of task completion order; speculative races resolve by the fixed rule of 12.6 |
| **Incrementality** | editing one function invalidates only its FAST/summary/plan/approximants (and callers on signature change) |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; probe budget 5% of `max_evals`; per-request planning wall budget 5 ms excluding user evaluations (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Backprop engine (training of learned approximants; consumer of derivative programs): [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)
- Rule catalog and container: [`functional-approx.md`](./functional-approx.md), [`functional-approx-tree-container.md`](./functional-approx-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`gradient-tree-container.md`](../../calculus/grad/gradient-tree-container.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md), [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md)
- Peer catalogs: [`integrals.md`](../../calculus/integral/integrals.md), [`limits.md`](../../calculus/limits/limits.md), [`series.md`](../series/series.md), [`sequences.md`](../sequences/sequences.md), [`residues.md`](../../calculus/residues/residues.md), [`partial-fractions.md`](../partial-fractions/partial-fractions.md), [`fourier-transforms.md`](../../transforms/fourier/fourier-transforms.md), [`laplace-transforms.md`](../../transforms/laplacian/laplace-transforms.md), [`mellin-transforms.md`](../../transforms/mellin-transform/mellin-transforms.md), [`hankel-transforms.md`](../../transforms/hankel-transform/hankel-transforms.md)
- Peer shadow-tree engines: see the table of section 10 (file names PENDING CONVENTION until all are written)

## 18.6 Open items

1. **Request and attribute spellings** (`approximate`, `fit`, `interp`, `ilt`, `regularize`, `$approx`, `@approx_rule`, `@approximate`) are not in the convention documents (PENDING CONVENTION).
2. **Error registry rows** for `E16111..E16118` and the **opcode range** `0x0130..0x013F` (extended `u16` space) have no registry entry; phase number 5.17 is proposed.
3. **Permanent id map** (`functional-approx-id-map.md`, `functional-approx-regex*.csv`) is specified (6.8) but not generated.
4. **Class heuristic**: the `table/law/recipe/warn` split of 5.4 is textual (88 `warn` leaves are the guard candidates); the counts will move when the generator learns more catalog idioms. The conversion of each `law` leaf into an executable `FaErrorLaw` (constants, hypothesis program) is hand-curated for the rows of 7.3 and **not yet automatic** for all 842.
5. **Interval arithmetic and multi-precision types** (needed for `Interval`, `BernsteinEllipse` proofs and for Gaver-Wynn-rho/Stehfest digits) are not defined in `$std::numerics`; until they are, the `RigorSet` rows that need them are limited to exact-rational ones (Stieltjes brackets, exact trapezoid constants).
6. **Strip-width probing** is heuristic (coefficient decay, AAA nearest pole); a wrong probe can only *demote* a bound (the hypothesis check of 8.3 step 1), never promote it, but it can pick a slower method; thresholds are design targets.
7. **Learned methods**: whether the FAST should *train* neural operators / flows (versus consuming models trained through the Weights Update & Backpropagation engine) is a scope decision; this spec only certifies.
8. **Composition of `Probabilistic` bounds** (8.2) uses a union bound; a tighter joint model is an open design choice.
9. **`budgets`, `law_slack`, `tau`, `n_dense_max`, hold-out fraction** are design targets to be tuned by the benchmark plan.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `functional-approx.md`, 3445 lines, SHA-256 `657be90fa63d0297fb958fe6f6481ad5d05dfd8318856d966d54eeac7e28130a` (identical to the container's coverage proof) |
| Catalog leaves | 2780 (1128 rows + 1652 rules), 120 chapters in 24 parts |
| Heuristic classes (section 5.4) | table 1110, law 842, recipe 740, warn 88 (sum 2780) |
| Target families (section 5.4) | basis P01-P06 931; derivative P07 479; integral P08 428; fast/forward P09,P10,P11,P17,P21 350; operator learning P12,P18 125; inverse P13,P14,P19,P22,P23 164; ill-posed P15,P24 183; flows P16,P20 120 (sum 2780) |
| Pattern-generating tables (6.4) | P08.C02 32 + P03.C02 33 + P07.C02 22 + P07.C18 17 + P17.C01 15 + P20.C01 22 = 141 leaves |
| `RegexSet` capacity check | 141 + about 20 built-in fusion transitions vs `max_set_patterns` 4096 -> 1 shard |
| Permanent-id plan | 120 blocks `0x00..0x77` (one per chapter), 136 free (`0x78..0xFF`); largest chapter P07.C13 has 53 leaves |
| Compile phase / opcode block | 5.17 / `0x0130..0x013F` (u16), PENDING CONVENTION |
| Error block | `E16111..E16118` (unused `E16119..E16199`), PENDING CONVENTION |
| Parser | `regen.parse` helper (read-only import); classification and numeric-check scripts in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3, no third-party libraries; results quoted in sections 7 and 17 |

The `class` split is a **heuristic text classification**, not a semantic proof; it exists to make the guard (`warn`), law (`law`), method-body (`recipe`) and table split explicit and reproducible. Regenerate this record whenever `functional-approx.md` changes (its SHA-256 is embedded above).
