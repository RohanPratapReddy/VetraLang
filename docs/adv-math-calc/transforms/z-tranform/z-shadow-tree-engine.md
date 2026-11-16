# Z-TRANSFORM SHADOW TREE (`ZST`) — AST-ALIGNED FORWARD / INVERSE Z-TRANSFORM TRAVERSAL, ROC-AWARE REGEX-DRIVEN PAIR MATCHING, PROPERTY-REWRITE, DIFFERENCE-EQUATION / FILTER PLANNING, AND ASYNC VERIFIED-RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Z-Transform Shadow Tree (ZST)**. It is the Z-transform analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST"), a sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST") and a **second instantiation of the Transform-Engine Core (TEC)** that the Fourier engine specifies once ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md), sections marked `[TEC]`: 3.1, 3.2, 6.9, 7.2-7.7, 8.4, 9.4, 10.0). The section numbering (1-19) and conventions of the GST/IST/FST are kept. The ZST is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`ZstNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment, recurrence loop and statement inside every function and class** in which a Z transform can be requested (bilateral, unilateral, inverse, DTFT/DFT specialisations, transfer functions, difference equations, filter analysis/design/realisation, multirate, generating functions, 2-D), **matches** each sequence expression against **two root subtrees**: the **forward subtree** ([`z-tree-container.md`](./z-tree-container.md), 1118 leaves of [`z-transforms.md`](./z-transforms.md)) and the **inverse subtree** ([`inv-z-tree-container.md`](../inv-z-transform/inv-z-tree-container.md), 843 leaves of [`inv-z-transforms.md`](../inv-z-transform/inv-z-transforms.md)), using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** a technique ladder (table pair, linearity, property rewriting with annulus propagation, rational / partial-fraction / residue / power-series inversion, difference-equation solving, filter mappings and structures, multirate identities, numeric circle inversion) and produces **transform plans** whose every result carries a **region of convergence (annulus)**, a **causality class**, an **exactness class** and a **verification stamp**.
- **NOTE**: The Z engine is a **thin instantiation of the TEC** plus a **Z-specific layer**. Reused **by section number, not restated**: types `TecSpace`, `TecValueType`, `TecStamp`, `TecResult` (3.1), the property application engine and its termination argument (7.3), pair lookup in forward and reverse keys (7.4, 6.9), composite recognition (7.5), distribution typing (7.6), region/space propagation (7.7), the verification contract (8.4), cost units and `TecConfig` budgets (9.4) and the hand-off protocol `TecHandoff` (10.0). The **Z-specific layer** is: the convention registry for `z` / `w = 1/z` / unilateral / bilateral / sampling period (7.2), the annulus (ROC) algebra and causality classification (7.7), the uniqueness requirement for inversion (7.7, 7.13), initial/final value guards (7.8), difference equations from code (7.9), stability decisions by Jury / Schur-Cohn (7.10), filter structures and the s-to-z maps (7.11), the Fourier / DFT / Laplace sampling relations (7.12), the inverse ladder (7.13), multirate and polyphase identities (7.14), exact integer arithmetic (7.15), special families (7.17) and the Z-specific adjoint rules (10.1).
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing the two catalogs with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) and in sections 7 and 10 were checked in pure Python (direct series sums, exact `Fraction` / big-integer arithmetic, direct DFT on circles, finite differences); **nothing in this specification was compiled or run** beyond those checks.
- **NOTE**: The route columns of section 5.4 (`TBL`, `MIR`, `PRP`, ...) are a **chapter-level classification** of catalog entries (with *computed* counts), not a semantic proof (same status as the `class` column of the GST and IST). Soundness never rests on them: every closed form is stamped (section 8.4).

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 1296 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `d73ab56e0cbe...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, loops that update a state `y[n] <- b0*x[n] + ... - a1*y[n-1]`, expressions, calls into `$std::signals`, `$std::advmath` and `$std::math`. Somewhere a **Z transform** is implied or requested: `ztrans(x, n, z)` of a symbolic sequence, `iztrans(X, z, n)` of a symbolic transform, the transfer function and stability of a recursive filter, the closed form of a recurrence, a bilinear-transform filter design, a polyphase decomposition, a generating function of a counting sequence, the first `L` samples of an impulse response. Evaluating that dynamically (a general-purpose symbolic summation at every use, or a blind partial-fraction expansion that forgets which region of the `z` plane was meant) costs search time at run time, repeats symbolic work and, worst, **returns the wrong sequence silently**: `z/(z - a)` is `a**n * u[n]` for `abs(z) > abs(a)` but `-a**n * u[-n-1]` for `abs(z) < abs(a)`. A **compile-time shadow tree** does the matching, ROC propagation, property rewriting, recurrence recognition and method choice *once per function*, caches the verified result, and lets every later call execute a precomputed plan: a closed-form transform with its annulus, a sequence generator (recurrence kernel, exact integers, or a circle-sampling program), or a filter program in a stated structure.

The defining differences from the integral, derivative and Fourier engines:
1. **A transform is a pair `(X(z), ROC)`, not a function of `z`.** The same algebraic `X(z)` with different annuli is a different sequence (uniqueness theorem, P06.C01 ordinal 29; the inverse catalog has a whole chapter, I:P03.C04, 14 leaves, and a 17-leaf forward group on it). The engine therefore carries a **`ZRoc` annulus plus a support hull `[n_lo, n_hi]`** on every result and refuses to invert without one (7.7, 7.13).
2. **Discrete rational structure dominates.** Most requests are rational in `z` (difference equations with constant coefficients): the engine plans **exactly** (integers, rationals, Gaussian integers, parametric fields) and decides stability **algebraically** (Jury, Schur-Cohn) rather than by root finding (7.10, 7.15).
3. **Code defines sequences by recurrences.** A loop `y[n] <- ... y[n-k] ...` is a *definition* of a sequence; the engine recognises it, builds the transfer function, solves it with initial conditions, and hands recurrence definitions to the **sequences engine** (7.9).
4. **The catalog stores the inverse with the ROC cell damaged.** In `I:P02.C02` (367 rows, mirror of the forward pair rows) the ROC text was lost at a pipe character in 359 rows (*computed*, 5.4); the inverse tree therefore keeps **one reverse index over the forward tree keyed by `(X text, ROC class)`** and recovers the region from the forward row (6.9).
5. **Z sits between four neighbours**: Laplace (`z = e**(s*T)`, bilinear / impulse-invariance / matched-Z maps), Fourier (`z = e**(i*w)`: DTFT, DFT as samples), series / sequences (power series in `w = 1/z`, generating functions, recurrences) and residues (contour inversion). Section 10 gives the exact interfaces.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong sequence** | every closed form is stamped by series re-expansion, round trip, Parseval or sampled sums before publish; ROC, causality, exactness and the verification stamp travel with it (7.7, 7.13, 8.4) |
| 2 | **ROC-correct** | one annulus algebra with exact propagation rules; inversion requires a selected region; ambiguous rational `X(z)` is an error or an enumerated list, never a guess (7.7) |
| 3 | **Fast** | exact `O(1)` perfect-hash lookup (forward and reverse key, ROC class in the key) first; regex only for fusion/family/text patterns; cost-ordered ladder (6, 7, 9) |
| 4 | **Exact where the data are integers** | `ExactRing` plans for integer-coefficient filters and recurrences; exact Jury / Schur-Cohn; bit-exact long division (7.15) |
| 5 | **Honest about theorems** | initial/final value, Parseval and DTFT specialisation are guarded by their hypotheses (7.8, 7.12); a failed hypothesis is `E16082`, not a formal value |
| 6 | **Low compute** | hash-consed CSE, memoised transform DAG, recurrence kernels with fixed-size state, second-order-section cascades, polyphase pruning, shared circle-sampling plans (9) |
| 7 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 8 | **Exhaustive** | every transform-requesting construct class in 5.1 is handled; every one of the 35 chapters (23 forward + 12 inverse) is bound in 5.4 |
| 9 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16081..E16088`; budgets on every search loop (7.1 termination guard) |
| 10 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic PRNG seeds for sample points, no completion-order dependence (12.6) |

## 1.3 Where the ZST sits

New compile phase **5.14 "Z Shadow"** (**PENDING CONVENTION**: phase number from the cross-engine allocation) after the Laplace shadow (5.13) and before the Mellin shadow (5.15), after *borrow / lifetime checking* (phase 5) and before *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, shapes, constants, sequence lengths and index ranges known) and runs again after monomorphization for generic functions (one ZST per instantiation, like VIR). It **needs the derivative GST** (parameter derivatives, coefficient sensitivities), the **sequences, series, residue, partial-fractions and limits engines**, and is *needed by* the GST in one direction: the **adjoint rules** of 10.1 (the gradient through a filter is the time-reversed filter; through a sampler the opposite sampler).

| # | Phase (compilation-engine section 1.4) | ZST involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | node types, constants, sequence lengths, `$const` coefficients, parameter ranges (`abs(a) < 1`) |
| 5 | Borrow / lifetime checking | ownership facts (no aliasing writes to a state buffer read by a recurrence) |
| 5.5 | Gradient Shadow (GST) | peer: derivative and adjoint plans |
| 5.6 | Integral Shadow (IST) | peer: Parseval and contour integrals, `TransformRequest` kinds 6 and 7 |
| 5.7 / 5.8 / 5.9 / 5.10 / 5.11 | Limits / Series / Residues / Partial-fractions / Sequences shadows | peers (10.3-10.6) |
| 5.12 / 5.13 | Fourier / Laplace shadows | peers on the shared TEC (10.8) |
| **5.14** | **Z Shadow (this spec; forward + inverse)** | **build ZST, match pairs, propagate ROC, rewrite properties, recognise recurrences, plan filters / inversions, verify** |
| 5.15 / 5.16 | Mellin / Hankel shadows | sibling transforms (10.8) |
| 5.17 | Functional-approximation tree | peer: numeric methods (10.7) |
| 6 | Decorator/macro expansion, monomorphization | re-key ZST per instantiation |
| 7 | VIR construction | consumes the plan: emits `zt.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted closed forms and recurrence kernels |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `ZT_*` ops (opcode block `0x0100..0x010F`, extended `u16`, 12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    ZST["Z Shadow Tree<br/>(SoA, same ids)"]
    FT["Forward subtree<br/>(1118 leaves, PHF)"]
    IT["Inverse subtree<br/>(843 leaves, PHF + reverse key)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Technique ladder<br/>(plan + cost model + ROC algebra)"]
    PEERS["Peer engines<br/>deriv GST / IST / residue / PF / limits / series / sequences / func-approx / Fourier, Laplace, Mellin, Hankel"]
    PLAN["ZstPlan<br/>(closed form + ROC + causality + exactness + stamp, or kernel program)"]
    VIR["VIR zt.* / Tier-1..3 JIT"]

    SRC --> AST --> ZST
    FT <--> ZST
    IT <--> ZST
    RX <--> ZST
    ZST --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "ZST" adds on top of existing pieces

| Existing piece | What it already provides | What the ZST adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel sequence-oriented annotation tree (request kind, direction, side, ROC, support hull, recurrence record) |
| Z Tree / Inverse Z Tree (containers) | rule lookup by head/shape, rule programs (`ZTransformKind` including `ChirpZNumeric`), the emitters named in the containers' flow diagrams (`ZTransformEmitter` / IIR-FIR solver, `InvZEmitter` / `ResidueLaurent`) | the **traversal that asks the right question for every node**, the annulus algebra, property rewrite engine, recurrence detection, stability decisions, filter planning, inverse selection, cross-engine hand-offs, verification |
| Derivative GST | derivative and adjoint plans | parameter-derivative certificates, **exact adjoint rules** for filter / sampler / Vandermonde outputs |
| Integral Shadow Tree | defining integrals | the ZST answers the IST's `TransformRequest` kinds 6 and 7 ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) and calls the IST for circle-Parseval integrals |
| Sequences / series engines | closed forms of recurrences, power-series expansions | the **transform-side** of both: transfer function, ROC, generating-function dictionary `w = 1/z`, truncation orders |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **sequence-pattern automaton** and the `$eval` expression lexer |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **ZST** | Z Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *sequence-region* node |
| **TEC** | Transform-Engine Core of the Fourier engine (3.2 there): the convention / property / pair / composite / distribution / region / stamp layer shared by the five transform engines |
| **Request** | A node asking for a Z-domain result: direction (`Forward`/`Inverse`), side (`Bilateral`/`Unilateral`), kind (transform, inverse, DTFT/DFT specialisation, difference-equation solve, filter analysis/design/realisation, multirate, generating function, 2-D), variables, convention, wish (`Symbolic`, `Numeric`, `Both`), tolerance |
| **Sequence region** | The sub-DAG below a request: all nodes that depend on the index variable `n` (or `z` / `w` for an inverse). Only region nodes get a `ZstNodeHot` record |
| **ROC / annulus** | The region of convergence `r_in < abs(z) < r_out`, `0 <= r_in < r_out <= inf`, with boundary behaviour and the status of `z = 0` and `z = inf` (`ZRoc`, 3.1) |
| **Support hull** | `[n_lo, n_hi]`, the smallest index interval containing the support of `x[n]` (`-inf` / `+inf` allowed); it decides causality and whether `z = 0` / `z = inf` belong to the ROC |
| **Causality class** | `Causal`, `AntiCausal`, `TwoSided`, `Finite`, `RightSided`, `LeftSided`, `Entire` (7.7) |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `N/G/P/...`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (shifted/scaled/modulated catalog sequence, product of steps, sum of catalog terms, convolution, polyphase form) as one catalog leaf or one property chain |
| **Convention** | The quintuple of 7.2: transform variable (`z` or `w = 1/z`), side, kernel sign, sampling period `T`, DTFT sign; there is no normalisation constant |
| **Property chain** | A sequence of peeled wrappers (delay, advance, scale `a**n`, reversal, `n`-weight, difference, accumulation, up/down-sampling) applied around a table pair (7.3) |
| **Pair** | A sequence/transform equation `x[n] <-> X(z), ROC` stored as a catalog row; forward lookup keys the sequence side, reverse lookup keys `(X text, ROC class)` |
| **Recurrence record** | `ZstRecurrence` (3.1): an LTI difference equation recognised in code, with initial conditions and forcing |
| **Technique ladder** | Fixed cost-ordered list of techniques (7.1); each rung either returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`ZstPlan`)** | Execution-ready description: closed-form program, recurrence/filter kernel program, circle-sampling program, ROC, causality, exactness, stamp |
| **Stamp (`TecStamp`)** | Verification evidence: `Tabulated`, `RoundTrip`, `Parseval`, `Quadrature`, `Symmetry`, `ProvenNone`, `Unverified` (8.4); the Z engine records *series recount* (first `L` samples by long division) as `RoundTrip` with `n_points = L` |
| **Exactness (`ZstExact`)** | `Symbolic`, `ExactRing` (bit-exact integers / rationals / Gaussian integers), `ExactConv`, `Asymptotic` (leading-order only, with an error class), `Float` with a stated error bound |
| **Summary (`FunctionZstSummary`)** | Interprocedural abstraction of a function used as a sequence or containing requests |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `ZST` annotation arrays, (2) `FunctionZstSummary`, (3) one `ZstPlan` per request, (4) emitted code (VIR / bytecode / kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: ZstDir : u8 { Forward = 0, Inverse = 1 }
$enum: ZstSide : u8 { Bilateral = 0, Unilateral = 1 }

$enum: ZstReqKind : u8 {
    None = 0, Ztrans = 1, Itrans = 2,                          # X(z) of x[n]; x[n] of X(z) + ROC
    Dtft = 3, Idtft = 4, Dft = 5, Czt = 6,                     # unit-circle / root-of-unity / spiral specialisations (7.12)
    Property = 7,                                              # stand-alone theorem request: IVT, FVT, Parseval, Abel (7.8)
    Recurrence = 8,                                            # solve a difference equation from code (7.9)
    Analysis = 9, Design = 10, Realize = 11,                   # transfer function / stability / response; s-to-z design; structure choice (7.10, 7.11)
    Multirate = 12, Pgf = 13, MultiD = 14,                     # polyphase / rate change; generating-function request; 2-D and d-D (7.14, 7.17)
    Asymptotic = 15, NumericInv = 16                           # coefficient asymptotics; circle/FFT inversion (7.13)
}

$enum: ZstNodeKind : u8 {
    Constant   = 0,   # no dependence on the index variable: factors out (linearity)
    Index      = 1,   # the index variable n itself
    Sequence   = 2,   # depends on n
    Parameter  = 3,   # depends on a $param field / requested parameter, not on n
    PiecewiseS = 4,   # step, window, ternary on n, floor/mod on n: split at breakpoints / recognised as S/W-class
    Impulse    = 5,   # delta[n - k] family
    Periodic   = 6,   # n mod N structure, (-1)**n, comb: known period
    Recurrent  = 7,   # value defined by a recurrence loop (7.9)
    Opaque     = 8    # foreign / unknown callee without summary: needs @zt_rule or numeric fallback
}

$enum: ZstMatchSource : u8 {
    None = 0, PhfExact = 1, PhfReverse = 2, RegexFusion = 3, RegexText = 4, NamedClass = 5, Structural = 6, UserRule = 7,
    Handoff = 8,          # result came from a peer engine (residue, PF, series, sequences, sibling transform, integral)
    Numeric = 9           # circle / contour / CZT program, flagged
}

$enum: ZstTechnique : u8 {                        # ladder rungs, section 7.1; value = default priority
    Table = 0, Linearity = 1, Shift = 2, Scale = 3, Reversal = 4, Derivative = 5, ProductConv = 6, Multirate = 7,
    Rational = 8, Recurrence = 9, Sampling = 10, GenFunc = 11, PartialFractions = 12, Residue = 13, Series = 14,
    Special = 15, Asymptotic = 16, Sibling = 17, Numeric = 18, None = 255
}

$enum: ZstCausal : u8 { Causal = 0, AntiCausal = 1, TwoSided = 2, Finite = 3, RightSided = 4, LeftSided = 5, Entire = 6, Unknown = 7 }
$enum: ZstStab : u8 { Stable = 0, Marginal = 1, Unstable = 2, Unknown = 3 }   # BIBO: unit circle in the ROC; Marginal: poles on abs(z) = 1 only
$enum: ZstExact : u8 { Symbolic = 0, ExactRing = 1, ExactConv = 2, Asymptotic = 3, Float = 4 }
$enum: ZstRing : u8 { Z = 0, Q = 1, GaussInt = 2, QParam = 3, AlgNum = 4, Float64 = 5 }   # coefficient ring of a plan (7.15)
$enum: ZstWish : u8 { Symbolic = 0, Numeric = 1, Both = 2 }
$enum: ZstRocPolicy : u8 { Require = 0, CausalDefault = 1, StableDefault = 2, Enumerate = 3 }   # inversion without a stated ROC (7.7)
$enum: ZstForm : u8 {                             # filter structures, 7.11
    Direct1 = 0, Direct2 = 1, Direct2T = 2, Cascade = 3, Parallel = 4, LatticeFir = 5, LatticeAllPole = 6, LatticeLadder = 7,
    StateSpace = 8, FreqSampling = 9, Cic = 10, Polyphase = 11, AllPassLattice = 12
}
$enum: ZstMap : u8 {                              # s-to-z maps, 7.11
    BilinearWarp = 0, BilinearPrewarp = 1, ImpulseInv = 2, StepInv = 3, FirstOrderHold = 4, MatchedZ = 5, BackwardEuler = 6, ForwardEuler = 7
}

$enum: ZstFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, Real = 16, Even = 32, Odd = 64, ConjSym = 128,
    Causal = 256, Finite = 512, Rational = 1024, IntegerCoef = 2048, FromText = 4096, MinPhase = 8192, LinearPhase = 16384, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: ZstNodeHot {
    u32 rule;            # forward or inverse tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # ZstNodeKind
    u8  match_source;    # ZstMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # ZstFlag bitset
    u8  technique;       # ZstTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: ZstNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 base_node;       # catalog-sequence node under a property chain (the matched pair)
    u32 chain_head;      # first wrapper of the property chain (7.3)
    u16 guard_note;      # DomainGuard id from the tree, if any
    str note;            # human-readable match/ladder trace (--emit=zt-trace only)
}
```

## 3.1 `[TEC]` The Z instantiation of the TEC types

`TecSpace`, `TecValueType`, `TecStampKind`, `TecStamp` and `TecResult` of the Fourier engine (3.1 there) are used **unchanged**. A Z result has `value_type = Function` (a function of `z` on its annulus) except for unit-circle specialisations of non-summable sequences (`u[n]`, `(-1)**n`, `e**(i*w0*n)`), which are `Distribution` results handed to the Fourier engine (7.12); `Series` is used for the **formal** transform of a sequence without a convergence claim (`Formal` space, e.g. `n!`). Spaces used: `Sequence` (`l1`, `l2`, exponential order), `Formal`, `Periodic` (periodic sequences), `Unknown`. What differs is the **convention** and **region** types, which a sibling supplies through the registry slots of 3.2 there:

```vetra
$struct: ZConvention {      # TEC convention slot for the Z engine (7.2); there is no normalisation constant
    u8  var;                # 0: z (X(z) = sum x[n]*z**(-n)); 1: w = 1/z (X(w) = sum x[n]*w**n, generating function)
    u8  side;               # ZstSide: 0 bilateral, 1 unilateral (n >= 0)
    i8  sign;               # kernel exponent sign: -1 (catalog: z**(-n)); +1 (texts using z**n)
    u8  dtft_sign;          # -1: e**(-i*w*n) (catalog); +1: e**(i*w*n)
    f64 T;                  # sampling period of a sampled-continuous request (z = e**(s*T)); 1 for a pure sequence
    u8  label;              # 0 A bilateral z; 1 B unilateral z; 2 C ordinary generating function (w); 3 D z**n texts; 4 E sampled (T)
}

$struct: ZRoc {             # the annulus with the bookkeeping of 7.7
    f64 r_in;  f64 r_out;               # 0 <= r_in < r_out <= +inf ; r_in = 0 and r_out = +inf: the whole plane
    u32 r_in_expr; u32 r_out_expr;      # handles of symbolic radii (abs(a), max(abs(a), abs(b))) or 0xFFFFFFFF
    u8  boundary_in; u8 boundary_out;   # 0 excluded, 1 included (conditional/Abel point set), 2 not decided
    i64 n_lo; i64 n_hi;                 # support hull; -inf / +inf as INT64_MIN / INT64_MAX
    u8  incl_zero; u8 incl_inf;         # derived: incl_zero = (n_hi <= 0), incl_inf = (n_lo >= 0) (7.7)
    u8  unit_circle;                    # 0 inside the annulus, 1 outside, 2 on a boundary, 3 undecided (decides DTFT existence and BIBO stability)
    u8  empty;                          # 1: no convergence anywhere (x[n] = 1 for all n, n! two-sided)
    u32 alternatives;                   # handle of the sorted list of the k + 1 candidate annuli of a rational X(z) with no stated ROC, or 0
}

$struct: ZRegion {          # what a ZstResult stores in the TEC `region` slot
    TecRegion tec;          # lo/hi hold r_in/r_out (one pair per alternative), guard_nodes the parameter guards (abs(a) < 1),
                            # strip_sigma = 0.5*ln(r_out/r_in) (log half-width; +inf for the entire plane), support_lo/hi = n_lo/n_hi, branch as in TEC
    ZRoc roc;
}

$struct: ZRat {             # rational structure of a transform (filled when class R); exact data, no floating point
    u32 num; u32 den;                   # coefficient array handles in z**(-1)
    i32 deg_num; i32 deg_den;           # degrees in z**(-1); zeros/poles at z = 0 and z = inf by difference
    u32 poles; u32 zeros;               # handles of (location, multiplicity) lists; exact (algebraic) when the ring allows
    i32 ord0; i32 ord_inf;              # pole orders at z = 0 and z = inf (negative: zero)
    u8  proper;                         # degree test in z
    u8  ring;                           # ZstRing of the coefficients
}

$struct: ZstRecurrence {    # an LTI difference equation recognised in code (7.9)
    u32 y_def; u32 x_def;               # sequence definitions (SSA names) of output and input
    u8  order_a; u8 order_b;            # N and M of  y[n] + sum a_k*y[n-k] = sum b_k*x[n-k]
    u32 a_coef; u32 b_coef;             # coefficient handles (constants, parameters or arrays)
    u32 init;                           # initial conditions y[-1..-N] (unilateral problems) or 0
    u32 forcing;                        # x as a sequence expression or 0 (homogeneous)
    u8  time_varying;                   # 1: coefficients depend on n: no Z solution (Opaque / numeric)
    u8  linear;                         # 0: nonlinear recurrence: no Z solution
}

$struct: ZstResult {        # extends TecResult (3.1 there) with the Z fields
    TecResult tec;                      # expr, conv slot is a ZConvention handle, value_type, space, stamp, err_bound, trail (region slot replaced by `region`)
    ZRegion region;
    u8  causal;                         # ZstCausal
    u8  side;                           # ZstSide
    u8  stab;                           # ZstStab (when the sequence is an impulse response)
    ZRat rat;                           # rational data or all-zero
    u8  exact; u8 ring;                 # ZstExact, ZstRing
    u8  asym_class;                     # for Asymptotic results: 0 none, 1 simple pole, 2 Darboux algebraic, 3 saddle point, 4 circle method
}

$struct: ZstStep {                      # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;      # status: 0 applied, 1 reduced, 2 handoff, 3 passed
    u32 child_request;
}

$struct: ZstFilterPlan {                # attached to Design / Realize / Analysis results (7.10, 7.11)
    u8 form; u8 map; u8 n_sections; u8 ring; u32 sections;           # ZstForm, ZstMap; second-order section table handle
    f64 warp_Wc; f64 warp_wc;                                        # analog/digital critical frequencies after pre-warping
    u8 stab; u8 jury_ok; u32 cost_mul; u32 cost_add; u32 n_delays;   # decision + cost per output sample (model units)
}

$struct: ZstPlan {
    u64 plan_hash;                      # content hash of (def, request, wish, tol, convention, roc_policy, rules_sha_fwd, rules_sha_inv, O-level)
    u8  dir; u8 req_kind;               # ZstDir, ZstReqKind
    u32 n_results;
    $arr[ZstResult] results;            # post-order; the last one answers the request
    $arr[ZstFilterPlan] filters;        # one per Design / Realize / Analysis sub-request
    $arr[ZstRecurrence] recurrences;    # recognised recurrences used by the plan
    u64 cost_estimate;                  # model units (9.2)
    u32 handoffs_issued;
}

$struct: FunctionZstSummary {
    u64 def_id;
    $arr[u32] requests;                 # request node ids inside the function
    $arr[u8] depends_on_param;          # bit matrix: result i depends on $param/input j
    u8  seq_class;                      # if the function is used as a sequence: class tag (6.3)
    u8  recursive;                      # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST, IST and FST: all ZST arrays are *parallel arrays over region-dense indices* (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region); `ZstNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `ZstResult` records are sparse (one per request plus one per reduced sub-request).

## 3.2 `[TEC]` The Z instantiation row, and where the Z mathematics departs from the design intent of the core

The instantiation row of the TEC table (3.2 of the Fourier engine) reads `Z / inverse Z | z**(-n) | annulus r_in < abs(z) < r_out | sequence growth | Laurent coefficient extraction | transposed Vandermonde | DTFT on abs(z) = 1`. This engine **keeps the row** and makes it precise:

| Slot | Z engine (this document) |
| :--- | :--- |
| Kernel | `z**(-n)` on `n in Z` (bilateral) or `n >= 0` (unilateral); the generating-function variable is `w = 1/z` (convention label C of `ZConvention`) |
| Region | the annulus of `ZRoc` (`3.1`), carried **with the support hull** that fixes `z = 0` and `z = inf` |
| Space set | `Sequence` (exponential order: `abs(x[n]) <= M*R**n` for `n >= 0` and `<= M*S**n` for `n < 0`), `Periodic`, `Formal`, `Unknown` |
| Inversion rule | Laurent coefficient extraction on a circle in the ROC: `x[n] = (1/(2*pi*i)) * oint X(z)*z**(n-1) dz`, **unique only once the annulus is fixed** (7.13) |
| Adjoint rule | the **conjugate-transposed** (Hermitian) Vandermonde `A[k,n] = z_k**(-n)`, i.e. `A^H[n,k] = conj(z_k)**(-n)`; for filters the **time-reversed** filter `H(1/z)`; for samplers the opposite sampler (10.1) |
| Discrete analogue | DTFT on `abs(z) = 1`; DFT as `N` samples at the roots of unity; CZT on spirals (7.12) |

**Mismatches with the design intent of the core (reported for reconciliation).**
1. **`TecConvention` (`ca`, `cb`) is Fourier-shaped.** The Z transform has **no normalisation constant and no kernel scale**; its conventions are the variable (`z` versus `w = 1/z`), the side (bilateral / unilateral), the exponent sign, the DTFT sign and the sampling period. This engine registers `ZConvention` (3.1) in the shared `TecConventionRegistry` under an engine-kind tag; `convert()` is a **variable substitution** `z -> 1/w` with Z-specific atom rules (7.2), not the scalar `m`/`c` rewrite of the Fourier engine.
2. **`TecRegion` is an interval set plus a strip.** The Z region is an **annulus with a support hull and two exceptional points** (`z = 0`, `z = inf`); the TEC slot is filled through `ZRegion.tec` (radii in `lo/hi`, log half-width in `strip_sigma`) and the Z-specific part lives in `ZRoc`. A sibling-neutral reading of `TecRegion` would add an optional exceptional-point set.
3. **No duality rung.** The TEC property engine (7.3) includes duality `T{G}(w) = 2*pi*g(-w)`. The Z kernel is not self-dual, so rung 7 of the Fourier ladder is **not instantiated**; its role (a mirror lookup) is played by **time reversal / `z -> 1/z`** and by the reverse index (6.9), neither of which raises the TEC measure `mu`.
4. **Distribution typing is nearly empty.** Sequences have no Dirac deltas; the Kronecker `delta[n]` is a function. TEC 7.6 matters only at the **unit circle** (DTFT of non-summable sequences) and is delegated to the Fourier engine (7.12).
5. **Table symmetry is weaker than in the Fourier case.** The inverse catalog is a role-swapped mirror of the forward one **only for 367 + 202 rows** (5.4); the rest is native (series, residue, PF, numerics, asymptotics, combinatorics, equalisation).
6. **Adjoint "transposed Vandermonde"** in the core table must read **conjugate-transposed** under the cotangent convention of the Fourier engine 10.1 (inner product `Re sum conj(a_k) b_k`).

---
# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes and **recurrence loops**; assign `node_kind` relative to each request's index set; `height`; hash-cons id; canonicalize | per function | ZST skeleton, `ExprDag` view |
| B | **Match** | For each sequence-region node: forward PHF (or **reverse** PHF keyed by `(X text, ROC class)` for inverse requests) -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Region** | Support hull `[n_lo, n_hi]`, ROC annulus, causality, symmetry flags (`Real`, `Even`, `Odd`, `ConjSym`, `Causal`, `Finite`), growth rate (limits hand-off), stability, rational structure `ZRat`, convention of each matched row | per request (interval arithmetic + peer limit queries) | `ZRegion`, flags |
| D | **Plan** | Technique ladder with cost model and budgets (7, 9): convention alignment, property chains, recurrence solving, inversion route, filter mapping/structure, reduced sub-requests, hand-offs | per request (tasks) | `ZstPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): series recount, round trip through the opposite direction, Parseval on the unit circle, sampled sums on a circle, symmetry | per result | stamped `ZstResult`s |
| F | **Emit** | Instantiate rule programs through `ZTransformEmitter` / `InvZEmitter` (containers, flow diagrams) and kernel generators into VIR / bytecode / kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` closed form unless `ZstConfig.tec.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

## 4.2 Stage A — iterative post-order traversal

The traversal is the FST's (4.2 there): iterative post-order with an explicit stack (no recursion, `O(nodes)`), hash-consed ids, canonicalisation before hashing, SSA renaming. The Z-specific parts:

- **Canonicalization before hashing** (so the PHF key matches the container's key32, the FNV-1a of the whitespace-free catalog expression): `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `u[n - k]` kept as a **step head with an affine argument**, `delta[n - k]` as an impulse head, `x[-n - 1]`-style anti-causal steps normalised to `u[-n - 1]`, `(-1)**n -> alt(n)`, `C(n + k - 1, k - 1) -> binom(n + k - 1, k - 1)`, `cos(w0*n)` / `sin(w0*n)` heads kept, `a**abs(n)` kept as the two-sided head `geo2`, `r**n * cos(w0*n)` merged into `damped_cos` only by fusion (6.4), associative-commutative operands sorted by hash-cons id. In **z-domain text** (inverse requests) `z**(-1)` forms and `z`-forms are brought to one normal form by a single rule: write `X` as `B(z)/A(z)` in **`z**(-1)`** (the form of the catalog's conventions line) and remember the original form as a presentation flag (`z`-form output is produced on request, 7.13).
- **Variable sets and roles**: a forward request names its index `V = {n}` (or `{n1, ..., nd}` for 2-D) and the transform variable `z` (a **fresh bound variable**, renamed so it cannot be captured). A node is `Sequence` if it depends on `n`; `Parameter` if it depends only on other varying symbols (a `$param` field, `a`, `r`, `w0`, `T`); `Constant` otherwise. For an **inverse** request the roles swap: `V = {z}`, the output index is fresh.
- **Recurrence loops are definitions.** A loop whose body assigns `y[n]` from `y[n - k]` (`k >= 1` constant) is not a statement sequence to be summed but a **sequence definition**; Stage A emits a `Recurrent` node and a `ZstRecurrence` candidate (7.9), and the sequence is then a normal operand for requests (`ztrans(y, n, z)`) without unrolling.
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `y#k`; a state variable updated in a loop is a **loop-carried definition** `y#k+1[n] = f(y#k[n-1], ...)`.

## 4.3 Statements and assignments

| Source form | ZST handling |
| :--- | :--- |
| `X <- ztrans(x, n, z);`, `X = ...;`, `e -> X;`, chained `a <- b <- e;` | one definition `X#k := request`; the plan result is bound to `X#k`; later uses of `X#k` as a sequence constant are `Constant` |
| `(Xa, Xb) <-- (ztrans(a, n, z), ztrans(b, n, z))`, `-->` | arity-checked parallel definitions; independent tasks sharing CSE and one convention check |
| nested group `<---`, `--->` | flattened to the same parallel set |
| compound assignment `S += ...`, `++ / --` | desugared to `S#k+1 := S#k op ...`; a **running sum** `S[n] = S[n-1] + x[n]` is the accumulation rule (`X(z)/(1 - z**(-1))`, P01.C01) |
| `+++` cumulative sum | accumulation; ROC `contains ROC(x) intersect {abs(z) > 1}` |
| assignment into a place (`y[n] <- ...`, `buf[i] <- ...`) | a sequence **definition** when the index is the loop variable (4.2); otherwise a plain store, request hoisted |
| `$const` / `$comptime` target | the request is evaluated at compile time (exact rational transform of a finite sequence, first `L` samples by exact long division) when its inputs are constants; the value is folded |

## 4.4 Control flow

| Construct | ZST handling |
| :--- | :--- |
| `$if / $elif / $else`, ternary **inside a sequence** | `PiecewiseS`: pieces are matched against the step/window classes `S`/`W` first (`u[n - k]`, `u[n] - u[n - N]`, finite windows); otherwise the planner splits at the predicate boundary on `n` (solve-engine hand-off for non-affine predicates), transforms each piece with its own sub-request (finite pieces are Laurent polynomials, ROC the plane minus `0`/`inf` by the support hull) and sums by linearity |
| `$if` **around** a request | planned once per branch; both plans cached; the runtime picks one |
| `$switch` / `$match` on the sequence | arm-wise split as for `$if`; unreachable arms dropped |
| `$loop`, `$for`, `$while`, for-each | **loop over `n` that defines `y[n]`** from earlier values: recurrence definition (4.2). **Loop-invariant sequence** (hash-cons id independent of loop variable and state): request hoisted. **Loop-variant** with the loop variable as a parameter (`ztrans(a**n * u[n], n, z)` per `a`): planned once as a *parametric* request `X(z; a)` with the guard `abs(a) < abs(z)`. A `$for` that slices, windows and transforms blocks (`x[m*H : m*H + L]`) is a framed DFT/DTFT workload and is handed to the Fourier engine (7.12) |
| `$break` / `$continue` / `pass`, early `$ret` | desugared to control edges; no effect on a plan; an early exit inside a recurrence loop makes the sequence **finite-duration** (support hull from the loop bound) |
| `$yld` generators | a sequence produced by a generator is a **causal** sequence indexed by the yield count; the recurrence kernel is stateful and streamable (12.5) |
| `$try / $catch / $finally`, `$defer` | `ZstError` values (section 16) are ordinary results; a failing request raises at the call site unless `strict` |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; **cascaded filter stages** `H1 -> H2` are one transfer function `H1(z)*H2(z)` (11.1); no transform crosses a state transition |

## 4.5 Calls, functions, classes

**Calls.** For `y <- F(a, b)` where an argument slot is a sequence:
1. *Intrinsic / library sequence* with a catalog leaf (`u[n]`, `delta[n]`, geometric/polynomial/binomial/trig sequences, windows, Fibonacci/Catalan/Legendre/Chebyshev families, PMFs `Poisson/Binomial/Geometric/NegativeBinomial`, `$std::math` special sequences) -> matched by section 6 (`PhfExact`, `PhfReverse` or `NamedClass`).
2. *User function used as a sequence* `ztrans(f, n)` with `f` a `$fn` of `n` -> the callee body is **inlined symbolically** when it is a single pure expression within `inline_budget`, else summarised (`FunctionZstSummary`): a body with control flow becomes a `PiecewiseS` sequence, a body with a recurrence loop becomes `Recurrent`, a body with foreign calls or mutation becomes `Opaque`.
3. *Recursive function (SCC)* `f(n) = c1*f(n-1) + c2*f(n-2)` -> **the function is a recurrence**: the call graph SCC is converted to a `ZstRecurrence` (7.9); non-linear or index-dependent coefficients give `Opaque`.
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@zt_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the numeric ladder (7.16) flagged `Numeric`, else error `E16081`.

**Classes (`$cls`).** `$param[...]` fields (and `$pbuf`, `$preg`, ...) read by a sequence are **`Parameter`** nodes: a request depending on them is planned as a parametric request, so the class summary records `d transform / d field` availability (10.1). Typical classes: a **digital filter** (coefficients `b`, `a` or poles/zeros as parameters; methods `step(x)`, `H(z)`, `freqz`, `is_stable`), an **IIR/FIR section** with state buffer, a **multirate stage**, a **PGF-carrying random variable** (`Poisson(lam)` with method `pgf`), an **EMA / momentum optimiser state** (`m = beta*m + (1 - beta)*g`, the machine-learning chapter P06.C12), a recurrence-defined number family. Each `$mtd` gets its own ZST/summary keyed by `(impl, method, instantiation)`. A `ClassZstSummary` unions the requests of all methods; the state-buffer fields of a filter are `Parameter` only if the recurrence coefficients read them, never the state values themselves. Virtual dispatch uses the concrete summary when devirtualised; otherwise the call site uses the conservative union.

## 4.6 Equations and implicit constructs

| Construct | ZST handling | Catalog leaves used |
| :--- | :--- | :--- |
| Difference equation `y[n] + sum a_k*y[n-k] = sum b_k*x[n-k]` | transfer function `H(z) = B/A`, poles/zeros, initial-condition solve, natural/forced split (7.9) | Z:P06.C05 (78), I:P03.C03/C04 |
| Convolution `conv(h, x)`, FIR filtering, `integrate`-free sums `sum(h[k]*x[n-k])` | product in the Z domain `H(z)X(z)`; direct versus FFT chosen by the Fourier engine cost model (10.8) | Z:P01.C01, Z:P06.C02 |
| Correlation / autocorrelation, PSD of a random sequence | `X(z)Y*(1/z*)`, `X(z)X*(1/z*)`, ROC intersect with the inverted region; Wiener-Hopf factorisation | Z:P06.C02 (21-24), Z:P06.C04 (PSD group), I:P03.C09 |
| Accumulator, differentiator, leaky integrator, comb, notch, all-pass | recognised **filter classes** with closed-form `H(z)` and pole/zero facts (7.11) | Z:P06.C05, Z:P06.C12 |
| Sampling `x[n] = x_c(n*T)`, ZOH/FOH/impulse-invariant equivalents | s-to-z maps and the sampled-signal relations with Laplace (7.11, 10.8) | Z:P06.C03, Z:P06.C04 (3 groups, 31 rows), Z:P06.C06 |
| Up/down-sampling, polyphase, noble identities, filter banks | multirate rewriting with ROC `r**(1/L)`, `r**M` (7.14) | Z:P06.C02 (26-34), Z:P06.C07 |
| Generating functions, PGFs, counting sequences, `[w**n] A(w)` | the dictionary `A(w) <-> Z_+{a}(1/w)`; series / sequences hand-off (7.17) | Z:P06.C09, C10; I:P03.C07, C08 |
| Spectral factorisation, equalisation, deconvolution, Prony / Pade / Ho-Kalman | inverse problems on rational data: algebraic where exact, regularised numerics otherwise (7.13, 7.16) | I:P03.C09 |
| 2-D / d-D sequences `x[n1, n2]` | separable products, Reinhardt-domain ROC, quadrant filters (7.17) | Z:P06.C11 |
| Discrete state space `x[k+1] = A*x[k]` | `Z{A**n u[n]} = z*(z*I - A)**(-1)` (matrix engine hand-off), stability by `rho(A) < 1` / Lyapunov (7.10) | Z:P05.C01, Z:P06.C05 |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the ZST | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant factor | `Constant` | none |
| identifier equal to the index variable | the variable `V` | `Index` | none (class `N`) |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a` | linearity split (ROC intersect, then re-derived after cancellation, 7.7) | `Sequence` | `Linearity` |
| `a * b` | constant-factor extraction; **scaling** `a**n * x[n]`, alternating `(-1)**n`, **modulation** `cos/sin(w0*n)`, `e**(i*w0*n)`, `n**k` weighting, general product (complex convolution) | `Sequence` | `Scaling in z-Domain`, modulation rows, `z-Domain Differentiation`, `Multiplication in Time` |
| `a / b` | `x[n]/n`, `x[n]/(n + k)` (integration in `z`), rational in `n` (via series), `1/n` | `Sequence` | `Division by n` family (P06.C02 12-14) |
| `a ** b` | geometric `a**n`, powers `n**k`, `a**abs(n)`, `a**(n mod N)` | `Sequence` / `Periodic` | table rows (P01.C02, P06.C04) |
| `x[n - k]`, `x[n + k]` | **delay / advance**; unilateral initial-condition terms (7.3) | `Sequence` | `Time Delay / Advance` (bilateral, unilateral k = 1, 2, general) |
| `x[-n]`, `x[k - n]` | time reversal (annulus inverted) | `Sequence` | `Time Reversal` |
| `x[M*n]`, `x[n/L]` (zero-stuffing), `x[floor(n/L)]` | down/up-sampling, ZOH interpolation | `Sequence` | P06.C02 26-34, P06.C07 |
| `conj(x)`, `re(x)`, `im(x)` | conjugation / symmetry rules | `Sequence` | `Complex Conjugation`, P06.C01 35-40 |
| `n * x[n]`, `diff(x)`, `x[n] - x[n-1]` | `z`-differentiation, forward/backward difference | `Sequence` | `z-Domain Differentiation`, `Forward/Backward Difference` |
| `sum(x[k], k, -inf, n)` | accumulation | `Sequence` | `Accumulation` |
| `conv(x, y)`, `sum(x[k]*y[n-k], k)` | convolution theorem (ROC intersect) | `Sequence` | `Convolution in Time` |
| `delta[n - k]`, `u[n - k]`, `rect`-type windows | impulse / step / window atoms | `Impulse` / `PiecewiseS` | rows of P01.C02, P06.C04 |
| `abs`, `max`, `min`, `floor`, `mod`, ternary on `n`, `$match` on `n` | piecewise / periodic sequences | `PiecewiseS` / `Periodic` | section 4.4, periodic group (9 rows) |
| `x[n]`, `a[i]`, `sum(...)` over an index, `x[(n - m) % N]` | sampled data / circular shift: DFT specialisation | `Sequence` | P06.C03 (DFT), P06.C08 |
| `ztrans(...)`, `iztrans(...)`, `$eval("ztrans ...")`, catalog `Z{...}` / `Z**(-1){...}` text | **a request** | request | 6.6, 6.7 |
| `lfilter`, `filter`, `freqz`, `tf2zpk`, `bilinear`, `tf2sos`, `decimate`, `resample` | **filter requests** (analysis, design, realisation, multirate) | request | 6.7, 7.9-7.14 |
| `A @ B`, `$einsum` over a time index, `$eigval` | state-space / matrix sequences `C*A**n*B`, resolvent `z*(z*I - A)**(-1)` | `Sequence` (matrix-valued) | Z:P05.C01, Z:P06.C05 |
| `(a, b, c)` tuple, multi-index `x[n1, n2]` | componentwise / separable multi-D | `Sequence` | Z:P06.C11 |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the ZST adds no statement kinds, it only recognises **where a request or a recurrence definition sits**, what it depends on, and which statement sequences are **filter cascades** (11.1). `$jump` regions are not hoisted.

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.14) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment); recurrence loops are reconstructed from loop-carried registers |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Activation / loss expressions given as strings | regex lexer path; the 318 Sentinel activation names by registry name (`NamedClass`) |
| Sampled data (arrays, buffers, tensors) | finite sequence: transform is a Laurent polynomial; DFT specialisation planned by the Fourier engine (7.12) |
| Foreign snippets (`$translate: true`) | translated to VIR first; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first (block diagrams of filters become cascades/parallels) |

## 5.4 Catalog binding: every chapter of both catalogs and both containers

*Computed* from [`z-transforms.md`](./z-transforms.md) (SHA-256 `d73ab56e...`, **1118 leaves = 587 rows + 531 rules**, 23 chapters, 6 parts) and [`inv-z-transforms.md`](../inv-z-transform/inv-z-transforms.md) (SHA-256 `f3669f89...`, **843 leaves = 627 rows + 216 rules**, 12 chapters, 3 parts): **1961 leaves, 35 chapters**.

**Route legend** (how the ZST reaches the leaves of a chapter):

| route | meaning | reached by |
| :-: | :--- | :--- |
| `PRP` | property / theorem / convention rules (rule leaves) | rewrite engine 7.3 (`Structural`), ROC algebra 7.7, theorem guards 7.8 |
| `ROC` | existence, annulus and causality theory | ROC algebra and classification 7.7 (forward only) |
| `REL` | relations to Laplace, DTFT, DFT, generating functions, Mellin, Dirichlet, Newton, Hilbert | sampling relations 7.12, hand-offs 10.8 |
| `TBL` | pair rows (impulses, steps, powers, exponentials, trig, special sequences, windows, periodic, two-sided) | forward PHF + regex fusion; reverse PHF for the inverse side |
| `MIR` | inverse rows that are role-swapped copies of forward rows | reverse index over the forward tree (6.9) |
| `NAM` | Sentinel activation library (`named`): sampled causal `f(n*T)*u[n]` | `lookup_name`; tag-driven plan (below) |
| `MAP` | sampled-continuous, ZOH and impulse-invariant equivalence rows | s-to-z maps 7.11, Laplace hand-off |
| `PRB` | probability mass functions, random-process sequences, PSDs, PGFs, Markov chains, queues | 7.17, series/sequences hand-off |
| `RFM` | "same `X(z)`, different ROC, different sequence" families | ROC selector 7.7 |
| `SYS` | rational systems: transfer function, stability, difference equations, structures | 7.9, 7.10, 7.11 |
| `FLT` | digital filter design (bilinear, impulse invariance, windows, Butterworth/Chebyshev/Bessel, transformations) | 7.11 |
| `MUL` | multirate, sampled-data systems, digital control | 7.14, 7.11 |
| `ALG` | Goertzel, CZT, DFT, spectral estimation, Levinson / Burg / Prony / Wiener | 7.12, Fourier hand-off |
| `GEN` | combinatorial generating functions and linear recurrences | 7.9, 7.17 |
| `MDZ` | multidimensional Z transform | 7.17 |
| `MLO` | machine-learning / optimisation links (EMA, momentum, schedules, state-space layers) | 7.9, 7.11 |
| `CTR` | contour / residue inversion theory | 7.13 (residue rung) |
| `SER` | power-series, long-division, recurrence expansions | 7.13 (series rung) |
| `PFE` | partial-fraction expansion tables (both bases, every pole case) | 7.13 (PF rung) |
| `NUM` | numerical inversion (circle / FFT, Abate-Whitt, Pade, aliasing) | 7.13, 7.16 |
| `ASY` | coefficient asymptotics (Darboux, Flajolet-Odlyzko, saddle point) | 7.13 (asymptotic rung) |
| `COM` | combinatorial classes: from the transform back to counting sequences | 7.17 |
| `RLZ` | transfer functions to impulse responses, inverse filtering, equalisation, factorisation, realisation | 7.13, 7.17 |

| Chapter | leaves (rules + rows) | Route | Note |
| :--- | :-: | :-: | :--- |
| **Forward Part P01 Foundations** | 51 | | |
| P01.C01 Core Z-Transform Rules | 19 (19 + 0) | PRP | linearity, DTFT/Laplace specialisation, delay/advance (unilateral k), scaling, reversal, conjugation, `z`-derivative, accumulation, differences, convolution, product, IVT/FVT, Parseval |
| P01.C02 Z-Transforms Table | 32 (0 + 32) | TBL | impulses, steps, powers, exponentials, logs, trig/hyperbolic, Fibonacci/Catalan/Legendre/Chebyshev |
| **P02 Advanced** | 13 | | |
| P02.C01 Advanced Z-Transform Rules | 7 (7 + 0) | PRP | |
| P02.C02 Probability, Activation, Matrix | 6 (0 + 6) | TBL | PMFs, ReLU sampled, `A**n u[n]` |
| **P03 Calculator coverage** | 11 | | |
| P03.C01 Core Calculator Rules | 6 (6 + 0) | PRP | linearity, delay, advance, damping, `n`-multiplier, convolution |
| P03.C02 Rational & Sampled Pairs | 5 (0 + 5) | TBL | |
| **P04 Sentinel activation library** | 318 | | |
| P04.C01 .. P04.C04 | 87 + 63 + 74 + 94 (0 + 318) | NAM | sampled causal `f(n*T)*u[n]`; see tag counts below |
| **P05 Advanced domains** | 6 | | |
| P05.C01 Advanced Domain Z-Transforms | 6 (0 + 6) | TBL | FIR, IIR, state space, Toeplitz symbol, ARMA, Kalman factorisation |
| **P06 Extended handbook** | 719 | | |
| P06.C01 Definitions, Existence and ROC Theory | 46 (46 + 0) | ROC | annulus, sidedness, BIBO, uniqueness, poles at `0`/`inf`, symmetry |
| P06.C02 Properties and Theorems (Extended) | 49 (49 + 0) | PRP | unilateral delay/advance, modulation, falling factorials, binomial transform, correlation, Parseval, up/down-sampling, polyphase, IVT/FVT conditions, Abel/Tauber |
| P06.C03 Relations (Laplace, DTFT, DFT, GF, ...) | 25 (25 + 0) | REL | |
| P06.C04 Extended Pair Tables | 220 (0 + 220) | TBL 152, MAP 31, PRB 20, RFM 17 | each pair states its ROC |
| P06.C05 Rational Systems | 78 (78 + 0) | SYS | transfer function, Jury, Schur-Cohn, Lyapunov, solutions, filter classes, linear phase, structures |
| P06.C06 Digital Filter Design | 42 (42 + 0) | FLT | impulse/step invariance, bilinear warping, matched-Z, Butterworth/Chebyshev/Bessel, windows, Kaiser, Thiran, zero-phase |
| P06.C07 Multirate, Sampled-Data, Control | 63 (63 + 0) | MUL | noble identities, polyphase, CIC, half-band, QMF/lifting, ZOH/FOH, modified Z, PID, Kalman, IMC, PLL |
| P06.C08 Algorithms (Goertzel, CZT, spectral estimation) | 26 (26 + 0) | ALG | |
| P06.C09 PGFs, Random Sequences, Markov, Queues | 42 (42 + 0) | PRB | |
| P06.C10 Combinatorial GFs and Linear Recurrences | 36 (36 + 0) | GEN | |
| P06.C11 Multidimensional Z-Transform | 27 (27 + 0) | MDZ | |
| P06.C12 ML and Optimisation Links | 65 (65 + 0) | MLO | |
| **Inverse Part P01** | 42 | | |
| I:P01.C01 Core Inverse Rules | 17 (17 + 0) | PRP | contour, residues (n >= 0 and n < 0), Laurent, mirrored properties, simple/repeated/complex poles, long division, DTFT inversion |
| I:P01.C02 Inverse Table | 25 (0 + 25) | TBL | |
| **I:P02 Inverted catalog coverage** | 367 | | |
| I:P02.C01 Inverted Catalog Pairs | 367 (0 + 367) | MIR | 355 verbatim role swaps; **359 with the ROC cell cut at a pipe** (6.9) |
| **I:P03 Extended inverse handbook** | 434 | | |
| I:P03.C01 Contour and Residue Methods | 24 (24 + 0) | CTR | |
| I:P03.C02 Power-Series, Long Division, Recurrences | 23 (23 + 0) | SER | |
| I:P03.C03 Partial-Fraction Tables (both bases) | 28 (28 + 0) | PFE | |
| I:P03.C04 ROC-Dependent Inverses | 14 (14 + 0) | RFM | |
| I:P03.C05 Extended Inverse Pair Tables | 235 (0 + 235) | TBL | 202 verbatim role swaps of P06.C04 rows, 33 native (PF worked 7, symbolic ROC families 3, filters 7, deconvolution 2, non-rational 14) |
| I:P03.C06 Numerical Inversion | 20 (20 + 0) | NUM | |
| I:P03.C07 Asymptotics of Coefficients | 29 (29 + 0) | ASY | |
| I:P03.C08 Combinatorial Classes | 24 (24 + 0) | COM | |
| I:P03.C09 Transfer Functions to Impulse Responses | 37 (37 + 0) | RLZ | |

*Computed route totals.* Forward: `NAM` 318, `TBL` 201, `PRP` 81, `SYS` 78, `MLO` 65, `MUL` 63, `PRB` 62, `ROC` 46, `FLT` 42, `GEN` 36, `MAP` 31, `MDZ` 27, `ALG` 26, `REL` 25, `RFM` 17. Inverse: `MIR` 367, `TBL` 260, `ASY` 29, `PFE` 28, `CTR` 24, `COM` 24, `SER` 23, `NUM` 20, `PRP` 17, `RFM` 14, `RLZ` 37.

*Computed marker counts (heuristic text counts over expression and result cells).* Leaves mentioning a region of convergence (`ROC`, `abs(z)`, `all z`): forward 642, inverse 622; stability / Jury / Schur: 37 and 11; bilinear / Tustin: 16 and 2; polyphase / decimation / up-down-sampling: 22 and 3; generating-function wording: 37 and 19; DTFT / unit circle: 38 and 17; two-dimensional: 20 and 0; initial/final value: 7 and 1.

*Computed ROC classes of the forward pair rows* (269 non-activation rows, text heuristic): exterior `abs(z) > r` 201, interior `abs(z) < r` 22, annulus 15, plane / punctured plane 25, none stated 6. The 220 rows of P06.C04 give 163 / 19 / 14 / 24.

*Activation tags (forward `NAM`, 318).* Sampled sum evaluated by CZT / FFT 132, Lerch-transcendent or polylogarithm series 87, piecewise-linear rational 50, closed series over `k` 23, fractional-difference rows 6, other 20. The plan for a tag is `NamedClass -> tag route`: a **piecewise-linear** activation sampled as `T*n` has the rational transform with a double pole at `z = 1` (ReLU: `T*z/(z - 1)**2`; at `T = 0.5`, `z = 2` the sum and the closed form are both `1.0`); a **smooth** activation takes the series route (sigmoid: `1/(1 + e**(-t)) = sum_k (-1)**k*e**(-k*t)` for `t > 0` gives `1/2 + sum_(k>=0) (-1)**k*(q_k/z)/(1 - q_k/z)` with `q_k = e**(-k*T)`; at `T = 0.5`, `z = 2` both sides are `1.2102992`), ROC `abs(z) > 1`; the rest is the CZT/FFT evaluation of the sampled sum (7.12), flagged `Float`.

---
# 6. THE MATCHING ENGINE (Z TREES + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Index` | `O(1)` | no match needed (constant: factored by linearity) |
| 2 | **Forward PHF** on canonical key32 (container section 7), then canonical-hash verification (constants `a, r, w0, k, N, T` bound as *parameters* of the leaf, not compared by value); **for an inverse request, the native inverse PHF on the key of the `(X text, ROC class)` pair and then the reverse index over the forward tree** (6.9) | `O(1)`, <= 3 probes | `PhfExact` / `PhfReverse` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (integer shift, constant base, unit-modulus factor, equality marker, window class) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference -> `lookup_name` (activation registry, 318 `named` forward leaves; PMF constructors; Fibonacci/Catalan/Legendre/Chebyshev families) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by operator kind (sum, constant multiple, product, shift, scale, reversal, difference, accumulation, convolution, up/down-sampling, polyphase) | `O(1)` | `Structural` |
| 6 | `@zt_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (recurrence -> sequences; rational -> partial fractions / residue; series-friendly -> series; Fourier-type -> Fourier; continuous-time -> Laplace; Parseval/contour integral -> IST) | `O(1)` decision + async task | `Handoff` |
| 8 | Numeric ladder (7.16) | `O(evals)` | `Numeric` (flagged) |
| 9 | none of the above and numeric disabled | — | error `E16081` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST and FST (6.2 there): regular tree languages are bottom-up tree automata; nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The whole automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Z-specific consequences:

- Composite recognition (`catalog-sequence(n - k)`, `a**n * x[n]`, `cos(w0*n) * x[n]`, `x * x`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and the *non-regular* conditions specific to the Z transform (the shift `k` is an integer constant; the base `a` of `a**n` is a nonzero constant; a modulation frequency is constant; two window lengths are equal; the ROC class of a z-domain pair; the support-hull consistency; a relational parameter guard such as `abs(a) < 1`) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the ZST.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "idx" | "seq" | "cast:" type | "sel" | "zt:" kind | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "N"        # the index variable n
             | "C"        # constant w.r.t. the index set (any)  | "C0" "C1" "Cm1" "Ci" "Ck"   # value-specialised constants; Ck = integer constant (shift / factor)
             | "A"        # affine in N with integer-constant slope: a*N + b (shift / reversal / sampling trigger; slope +-1 = shift or reversal)
             | "E"        # real geometric a**N (base real constant, a != 0)
             | "Ge"       # complex-base geometric exp(c*N) / a**N with complex a
             | "Em"       # unit-modulus phase exp(i*C*N): frequency-rotation trigger
             | "Al"       # alternating sign (-1)**N
             | "T"        # sin or cos of C*N + C (modulation trigger)
             | "P"        # polynomial in N (N**k weighting trigger)
             | "B"        # binomial coefficient family C(N + C, C)
             | "S"        # step family u[A], -u[-A - 1], indicator of a half-line
             | "W"        # finite window: u[N] - u[N - C], indicator of a finite interval, piecewise sequence of bounded support
             | "I"        # impulse family delta[A]
             | "Z"        # periodic sequence of known period (N mod C, comb, (-1)**N)
             | "G2"       # two-sided geometric a**abs(N)
             | "Fa"       # factorial family N!, 1/N!, a**N/N!
             | "R"        # rational function of N (x[n]/n family)
             | "Q"        # sum of catalog-class terms (linearity candidate)
             | "Rz"       # rational function in z (inverse requests): B(z)/A(z)
             | "Y"        # z-domain expression (inverse requests): non-rational (log, sqrt, exp, arctan of z or 1/z)
             | "D"        # recurrence-defined sequence (ZstRecurrence)
             | "G"        # general unclassified sequence sub-expression
             | "U"        # unclassified
             | "M"        # matrix / tensor valued
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fdel, Fscl, Fmod)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (forward leaf n, or inverse leaf n with prefix "Ki")
```

The class lattice used by verify is `A < G2`, `E < Ge`, `Em < Ge`, with `T`, `S`, `W`, `I`, `Z`, `P`, `B`, `Fa` as separate branches, `Q` above sums, `Rz < Y`, and `G` above all (a `G` node can later be proved `E`/`P`/`A` and re-classified, never the reverse).

Examples (post-order, one node per line; `#id` prefix omitted in the pattern):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `a**n * u[n]` | `call:u/1 N` -> `S`; `pow/2 Ca N` -> `E`; `mul/2 E S` -> **`Kgeo_causal`** (row `a**n*u[n] -> 1/(1 - a*z**(-1)), abs(z) > abs(a)`) |
| `(1/3)**(n - 2) * cos(pi*(n - 2)/4) * u[n - 2]` | `sub/2 N Ck` -> `A`; `pow/2 C A` -> `E`; `call:cos/1 mul(C, A)` -> `T`; `call:u/1 A` -> `S`; `mul/3 E T S` -> **damped-cosine fusion** (`Fdamp`) then the delay chain on `A` |
| `n * a**n * u[n]` | `mul/2 N E` -> `P`-weighted `E`; `mul/2 .. S` -> **`Kramp_geo`** (row `n*a**n*u[n]`) |
| `a**abs(n)` | `call:abs/1 N` -> `A` (even); `pow/2 C A` -> `G2` -> **`Kgeo_two`** (row `a**abs(n) -> (1 - a**2)/((1 - a*z**(-1))*(1 - a*z)), abs(a) < abs(z) < 1/abs(a)`) |
| `conv(a**n * u[n], a**n * u[n])` | `mul/2 E S` -> `Fgeo`; `call:conv/2 Fgeo =` -> **square-by-equality**: `X(z)**2`, inverse `(n + 1)*a**n*u[n]` |
| `1/(1 - 0.5*z**(-1))/(1 - 2*z**(-1))` (z-domain, inverse request) | `sub/2 C1 mul(..)` -> `Rz`; `div/2 C1 Rz` -> `Rz` with **two pole magnitudes** -> three candidate annuli (7.7) |
| `sum_k delta[n - k*N]` | `sub/2 N mul(Ck, k)` -> `A`; `call:delta/1 A` -> `I`; `sum/2 I idx` -> **`Kcomb`** (periodic impulse train `1/(1 - z**(-N))`, `abs(z) > 1`) |
| `y[n] <- x[n] + g*y[n - D]` | `sel/2 y N` loop-carried -> `D`; recurrence record order `D` -> **`Kcomb_iir`** (`1/(1 - g*z**(-D))`) |

## 6.4 Compiling the rule automaton (`ZstRuleAutomaton`)

At build time the forward and inverse trees (and the built-in fusion table) are compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[EGe]`); `U` accepts any sequence class.
- **Pattern generation from catalog text**: catalog expressions use `n` for the index, `a, b, r, w0, N, k, L, M, T` for constants, `u[n - k]`, `delta[n - k]` heads; the generator tokenises the expression, maps constants to `C`, `n` to `N`, `n - k` to `A`, `a**n` to `E`, `x[n]`/`y[n]` to `G`, and moves each parenthesised side condition (`(k >= 0)`, `(abs(a) < 1)`, `(n >= 0)`, `(0 < r < 1)`) **and the ROC text** into a **`DomainGuard`** attached to the leaf; neither is part of the regex. A cell that ends in a dangling operator or comma (the pipe-cut defect of 6.9) is **rejected by the generator** (a build-time format error carrying the container errors of [`z-tree-container.md`](./z-tree-container.md) / [`inv-z-tree-container.md`](../inv-z-transform/inv-z-tree-container.md) section 13: `ZRuleNotFound` E8181, `ZROCViolation` E8182, `InvZROCMissing` E8190, `ZCatalogCorruptError` E8188, `InvZCatalogCorruptError` E8196), never compiled; its pair is then served through the reverse index of the intact forward row.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). `a**n*u[n]` loses to `n*a**n*u[n]`, which loses to `binom(n + k - 1, k - 1)*a**n*u[n]`.
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **integer-shift test** (`k` integer), **geometric-base test** (nonzero constant), **unit-modulus test** (the exponent of an `Em` factor is purely imaginary and linear in `N`), window-length equality, and the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: **269** flat-matchable forward pair rows (the 318 activation rows have only name patterns) and **260** native inverse pair rows (25 + 235): **529** flat patterns against `RegexLimits.max_set_patterns = 4096` -> 1 shard (partitioned by head family if the limit is lowered); the 747 rule leaves (531 + 216) are structural combinators, not flat patterns; the hot set holds only the fusion-trigger transitions (target: tens to low hundreds of patterns).
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the **pair** of tree SHA-256 values (forward container `33b5c833...`, inverse container `00cb538a...`; catalog SHAs in section 19).

### Built-in fusion families (each target is a catalog leaf, a rule, or a property chain)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / chain (catalog) | Verify |
| :--- | :--- | :--- | :--- |
| Constant multiple | `mul(C, U)` | `Linearity` | `C` free of `N` |
| Delay / advance | `call:F(A)`, `sel(x, A)` with `A = N - k` | table leaf `F` + `Time Delay / Advance` (bilateral; unilateral with initial-condition terms) | `k` integer constant |
| Geometric scaling | `mul(E, G)`, `mul(Ge, G)` | `Scaling in z-Domain`: `X(z/a)`, ROC scaled by `abs(a)` | `a` nonzero constant |
| Alternating sign | `mul(Al, G)` | `X(-z)`, same annulus | — |
| Frequency rotation | `mul(Em, G)` | `X(e**(-i*w0)*z)` | exponent imaginary-linear |
| Cosine / sine modulation | `mul(T, G)` | `(X(e**(i*w0)*z) +- X(e**(-i*w0)*z))/2` (`/(2i)` for sine) | `w0` constant real |
| `n**k` weighting | `mul(N, G)`, `mul(P, G)` | `z`-Domain Differentiation: `(-z*d/dz)**k X`; polynomial `p(-z*d/dz) X` | `ROC` unchanged |
| Division by `n` / `n + k` | `div(G, N)`, `div(G, add(N, Ck))` | integration in `z` (`P06.C02 #12-14`) | `x[0] = 0` or index `>= 1` |
| Difference | `sub(G, sel(G, N - 1))`, `sub(sel(G, N + 1), G)` | `(1 - z**(-1))*X`; unilateral forward difference with `x[0]` term | — |
| Accumulation | `sum(G, k, -inf, N)`, running sum recurrence | `X/(1 - z**(-1))`, ROC `intersect {abs(z) > 1}` | — |
| Convolution | `call:conv/2 G G`, `sum(mul(G(k), G(N - k)), k)` | `Convolution in Time`: product, ROC intersect | intersection non-empty (7.6) |
| Product of two catalog sequences | `mul(K, K)` | complex convolution on a circle; **closed rows** for geometric*geometric (`(a*b)**n`), geometric*cosine, step*anything | annulus product rule |
| Square (equality) | `call:conv/2 U =`, `mul(U, =)` | `X(z)**2` / the equal-base row (`(n + 1)*a**n*u[n]`) instead of a generic product | hash-cons equality |
| Causal geometric family | `mul(E, S)`, `mul(P, E, S)`, `mul(B, E, S)` | `a**n*u[n]`, `n*a**n*u[n]`, `binom(n + k - 1, k - 1)*a**n*u[n]` | guard `abs(z) > abs(a)` |
| Damped sinusoid | `mul(Ge, T, S)`, `mul(E, T, S)` | `r**n*cos(w0*n)*u[n]`, `r**n*sin(w0*n)*u[n]`, `cosh`/`sinh` variants | `r`, `w0` constants |
| Anti-causal / two-sided | `mul(E, S)` with `S = u[-N - 1]`, `G2` | anti-causal rows (`abs(z) < abs(a)`), `a**abs(n)` | sidedness of `S` |
| Finite window | `sub(S, S(N - L))`, `W` | `(1 - z**(-L))/(1 - z**(-1))`; whole plane except `0` | support hull |
| Impulse train / periodic extension | `sum(call:delta(sub(N, mul(Ck, k))), k)`, `Z` | `1/(1 - z**(-N))` factor; periodic rows | period integer |
| Up-sampling | `tern(eq(mod(N, L), 0), sel(x, div(N, L)), C0)` | `X(z**L)`, ROC `r**(1/L)` | `L` integer |
| Down-sampling | `sel(x, mul(M, N))` | `(1/M)*sum_k X(W**k*z**(1/M))`, ROC `r**M` | `M` integer |
| Polyphase | `add(sel(x, 2N), sel(x, 2N + 1))` with index-parity structure | `X0(z**2) + z**(-1)*X1(z**2)` | components cover all residues |
| Recurrence | `Recurrent` node | transfer function `B/A` and poles (7.9) | LTI, constant coefficients |
| Rational in `z` (inverse) | `div(Pz, Pz)` | class `Rz`; PF / residue / series rungs | degrees, pole set |
| Sum of catalog terms | `add(K, K)`, `add(Q, K)` | `Linearity` | each term transformable; **no split when the sum's ROC is larger than the intersection and the intersection is empty** (7.6) |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST and FST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h + 1` starts. Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The ZST uses the regex engine as a lexer and then the compiler's Pratt parser (the FST token set, 6.6 there, plus):

```
token regex additions (ASCII_ONLY, BYTES):
  KEYWORD  ::= ztrans|iztrans|Z|Z_\+|Z\*\*\(-1\)|u|delta|lfilter|freqz|tf2zpk|bilinear|decimate|goertzel|czt|residuez
  INDEXED  ::= [A-Za-z_][A-Za-z_0-9']*\[        # x[n - 1], u[n], delta[n]: bracket opens an index expression (balanced by the parser, not by the regex)
  CONJ     ::= \*(?=\[)                         # x*[n] in catalog text: conjugate sequence
  ABSBAR   ::= \\?\|                            # |z| and the escaped \|z\| of the catalog cells
```

The catalog's operator spellings `Z{x[n]}(z)`, `Z_+{x[n]}(z)`, `Z**(-1){X(z)}[n]` are parsed as request nodes (`{...}` groups the argument, the trailing `(z)` / `[n]` names the output variable). The ROC clause `, ROC: abs(z) > 1` (also `|z| > 1` and the escaped catalog form) is parsed as a **region annotation** attached to the request. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16086`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`ZstBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to tree leaves, for leaves that cannot be recognised from shape alone:

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `ztrans`, `iztrans`, `z_transform`, `inverse_z_transform`, `lfilter`, `filter`, `freqz`, `zplane`, `tf2zpk`, `zpk2tf`, `tf2sos`, `sos2tf`, `residuez`, `bilinear`, `impinvar`, `cont2discrete`, `decimate`, `upfirdn`, `resample_poly`, `czt`, `goertzel`, `deconvolve`, `$eval("ztrans ...")`, `$zt` (**PENDING CONVENTION**) |
| Sequence atoms | `u`, `delta`, `rect_n`, `comb_n`, `alt`, `binom`, `fib`, `lucas`, `catalan`, `legendre_P`, `chebyshev_T`, `chebyshev_U`, `harmonic`, `partition_p` |
| Window / FIR design constructors | `hann`, `hamming`, `blackman`, `kaiser`, `rect` (rows of Z:P06.C06) |
| Distribution (PMF) constructors | `Poisson`, `Binomial`, `Geometric`, `NegativeBinomial`, with method `pgf` (Z:P06.C09, P06.C04 PMF group) |
| Signals library | `$std::signals` filters, multirate, spectral estimation (periodogram, Blackman-Tukey, Levinson, Burg, Prony), Wiener, deconvolution |
| Advanced math | `$std::advmath` series/sequences/limits, generating-function and recurrence helpers |
| Layers / optimisers | Sentinel activation registry (`Activation("<name>")`) via `NamedClass`; optimiser state recurrences (EMA, momentum, Adam first/second moment, learning-rate schedules: Z:P06.C12) |
| Linear algebra | `$std::linalg`: matrix power, resolvent, Toeplitz/Hankel, state-space realisation (Z:P05.C01, I:P03.C09) |

A sequence intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the layout of the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `z-regex.csv`, `z-regex-sets.csv`, `z-id-map.md` (and the `inv-z-` counterparts). **These files are not produced by this specification** (design only).

**Permanent ids (design).** Neither catalog has an id column, so the ZST allocates ids by the word layout `word32 = bank << 16 | pid` with **`bank = 0x0014` forward, `0x0015` inverse** (**PENDING CONVENTION**; the integral engine uses bank `0x0000`, the Fourier engine proposes `0x0010`/`0x0011`; this engine leaves `0x0012`/`0x0013` to the Laplace engine) and `pid = block << 8 | slot`, where `block` = global chapter index in catalog order and `slot` = position of the leaf in its chapter, appended **never reused**. Forward: the 23 chapters take blocks `0x00..0x16` (largest chapter P06.C04, 220 leaves, fits one block). Inverse: the 12 chapters take blocks `0x00..0x0C`, **except that I:P02.C01 has 367 leaves (> 256 slots) and takes two consecutive blocks** (the *wide-chapter rule* `ceil(n/256)` of the FST), so the later inverse chapters shift by one block (13 blocks in all). Free blocks: forward 233, inverse 243. A regex hit carries the permanent id, resolved to the leaf through `pid_to_leaf[]`, then to the 8-byte hot leaf; ordinals change on rebuild, ids do not.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7), `named` leaves |

## 6.9 Forward and reverse keys: how the inverse subtree is matched `[TEC]`

The forward tree keys each pair by the FNV-1a of its **sequence-side** text. The inverse tree's native chapters (`I:P01.C02`, `I:P03.C05` native rows) key the **transform-side** text. The ZST keeps **one PHF per tree** and adds a **reverse index** over the forward tree (`TecPairIndex { fwd_phf, rev_index }`, 6.9 there). The Z-specific rule is that the **reverse key is `key32(canonical X(z) text, ROC class)`** where the ROC class is one of `E` (exterior `abs(z) > r`), `I` (interior), `A` (annulus), `F` (plane or punctured plane), `N` (not stated): *the transform text alone is not a key*, because the same `X(z)` is several pairs.

*Computed* (text heuristic over the 269 non-activation forward pair rows): **251 distinct `X(z)` texts**, **16 texts shared by more than one row** (18 extra rows: `z*(z + 1)/(z - 1)**3`, `z/((z - a)*(z - b))`, `1 - z**(-1)`, `T*z/(z - 1)**2`, PGF forms, and the 17-row *same `X(z)`, different ROC* group of P06.C04); with the ROC class in the key, **265 distinct keys** (4 keys still shared, resolved by shape and guard). The 318 activation rows are reverse-keyed by **name**.

- an inverse lookup `iztrans(X, z, n)` first probes the **native inverse PHF** (rational/residue/series chapters, `I:P01.C02`, native `I:P03.C05` rows), then the **reverse index**; a hit in the reverse index is exactly a mirror row of `I:P02.C01` / `I:P03.C05` without a second copy in the matcher (those chapters are `MIR`/verbatim, 5.4);
- **ROC recovery (catalog defect handled by design).** In `I:P02.C01` the ROC cell is the third text segment of the forward row and its unescaped `|z|` pipes cut it: *computed* **359 of the 367 rows end in a dangling comma** (for example `z**(-k),`, `1 / (1 - z**(-1)),`) and none keeps an `abs(z)` clause, while the 235 rows of `I:P03.C05` keep it (`ROC: abs(z) > 1/2`). The inverse subtree therefore stores for each `MIR` row **only the forward row id**; the region is read from the forward row's `DomainGuard`. When the request carries a ROC the probe filters the candidates by it; when it does not, a text key shared by rows of different ROC classes returns the **list** (policy `Enumerate`) or `E16085` (policy `Require`), never the first hit (7.7);
- the convention label of the hit decides the **conversion** (7.2): `z**(-1)` and `z` forms and `w = 1/z` forms are one key after canonicalisation (4.2);
- there is **no duality probe** (3.2, mismatch 3): a `Y`-class expression that is not an inverse key is matched against the forward tree *read as transform side* only through the reverse index above.

---

# 7. THE TECHNIQUE LADDER AND THE Z-ENGINE INSTANTIATION OF THE CORE

## 7.1 Order, rung contract and early exit

A request that is not satisfied directly by an exact table hit enters the **ladder**. Each rung takes a (sub-)request and returns one of: **Result** (verified closed form, recurrence/filter program, or numeric plan), **Reduced** (a new, strictly simpler sub-request; the rung's identity is recorded in the trail), **Handoff** (a typed task for a peer engine), or **Pass**. Rungs are tried in this default order; the cost model (9.2) may reorder *only* between the rungs marked "reorderable". Rung number = `ZstTechnique` value + 1.

| # | Rung (`ZstTechnique`) | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| 1 | `Table` — forward PHF / reverse PHF with ROC class / regex flat match (7.4, 6.9) | head matches a leaf | no |
| 2 | `Linearity` — sums and constant factors (7.3), ROC re-derived after cancellation (7.7) | `add`/`sub`/`mul(C, U)` at the root | no |
| 3 | `Shift` — delay, advance, unilateral initial-condition terms (7.3) | `x[n - k]`, `u[n - k]` | no |
| 4 | `Scale` — `a**n`, alternating sign, frequency rotation, cosine/sine modulation (7.3) | `Ge`, `Em`, `Al`, `T` factor times `G` | no |
| 5 | `Reversal` — `x[-n]`, `x[k - n]`, conjugation, real/imaginary parts (7.3) | those wrappers | no |
| 6 | `Derivative` — `n**k` weighting, `x[n]/n`, differences, accumulation (7.3) | `P`, `R`, difference, running sum | yes |
| 7 | `ProductConv` — convolution, product, correlation, powers `X**m` (7.5) | two non-constant factors, `conv` | yes |
| 8 | `Multirate` — up/down-sampling, polyphase, noble identities (7.14) | `x[M*n]`, `x[n/L]`, parity splits | yes |
| 9 | `Rational` — sums of geometric / polynomial-geometric terms, finite sums, closed `ZRat` (7.9) | class `E`, `P`, `B`, `Q` over a causal/anti-causal/finite support | yes |
| 10 | `Recurrence` — recurrence record to transfer function and solution (7.9) | `Recurrent` node, `Recurrence` request | yes (entry rung for those) |
| 11 | `Sampling` — Laplace / Fourier / DFT relations and the s-to-z maps (7.11, 7.12) | `T`-annotated requests, `Design`, `Dtft`, `Dft`, `Czt` | yes (entry rung for `Design`) |
| 12 | `GenFunc` — dictionary `A(w) <-> Z_+{a}(1/w)`, PGFs, EGF/Borel links (7.17) | `Pgf` requests, counting sequences | yes |
| 13 | `PartialFractions` — rational `X(z)` with a selected ROC (7.13) | inverse of class `Rz` | no |
| 14 | `Residue` — contour inversion with the `n`-regime split (7.13) | inverse of `Rz` / meromorphic `Y` | yes |
| 15 | `Series` — long division, power series, closed series catalog (7.13) | inverse of `Rz` / `Y`, first `L` samples | yes |
| 16 | `Special` — non-rational dictionary rows: `log`, `sqrt`, `exp`, `arctan`, Catalan, Legendre, Chebyshev generating functions (7.17) | class `Y` | yes |
| 17 | `Asymptotic` — Darboux / transfer / saddle point (7.13) | wish allows `Asymptotic` exactness | yes |
| 18 | `Sibling` — Laplace / Fourier / Mellin / Hankel hand-off (10.8) | continuous-time origin, unit-circle distribution, Dirichlet link | yes |
| 19 | `Numeric` — circle/FFT inversion, CZT, Abate-Whitt (7.16) | all above `Pass`, or the cost model says cheaper | no (always last in the symbolic wish) |

**Direction-specific entry.** *Forward sequence*: rungs 1-9, then 10 (if `Recurrent`), 12, 16, 18, 19. *Forward `Recurrence` request*: rung 10 first, then the transform rungs on its forcing term. *Inverse*: rung 1 over the native inverse PHF **and** the reverse index (ROC class in the key), then 2-5 (mirrored property rules of I:P01.C01 and the ROC-dependent chapter), then 13, 14 or 15 by cost for rational spectra, 16 for non-rational, 17 only for an `Asymptotic` wish, 18, 19. *`Design` / `Realize` / `Analysis`*: rung 11 / the filter planner (7.10, 7.11) then rung 9. *Ill-posed inverse* (deconvolution at a zero of `H`, spectral factorisation of a non-factorable symbol, class `ILL` in the equalisation chapter): rung 19 only, with regularisation (7.16).

**Reduction measure.** Every `Reduced` step must lower the TEC measure `mu(request) = (wrapper_depth, node_count, dual_budget_left)` in lexicographic order (7.1 of the Fourier engine); **the Z ladder has no duality rung, so `dual_budget_left` is the constant 0** and `mu` is a pure `(wrapper_depth, node_count)` order, which makes termination simpler than in the Fourier case. A rung that cannot show a decrease returns `Pass`; with `ladder_budget` (target default 256 per request) as the global guard (`E16087`). Rungs 13-15 are **reductions to a different request form** (an inverse of a rational function becomes a list of inverse requests on strictly smaller denominators) and are accepted because the denominator degree is a second component of the measure: `mu_Z = (wrapper_depth, node_count, deg_den)`.

---

## 7.2 `[TEC]` Convention registry and automatic conversion

The registry holds `ZConvention` (3.1) instead of the Fourier `(ca, cb)` pair; the general design (a registry that **derives** every constant from one definition, an idempotent conversion, a priority order for the request convention, never inferred from numeric values) is the TEC's.

| label | name | definition | ROC statement | `1` |
| :-: | :--- | :--- | :--- | :--- |
| A | bilateral `z` (**catalog default**) | `X(z) = sum_(n=-inf..inf) x[n]*z**(-n)` | annulus `r_1 < abs(z) < r_2` | `x = delta[n]` gives `1`, all `z` |
| B | unilateral `z` | `X_+(z) = sum_(n=0..inf) x[n]*z**(-n)` = `Z{x[n]*u[n]}` | exterior `abs(z) > R_+` including `z = inf` | initial conditions enter the shift rules |
| C | ordinary generating function | `A(w) = sum_(n>=0) a_n*w**n`, `w = 1/z`: `Z_+{a}(z) = A(1/z)` | disc `abs(w) < 1/R` | `A(w) = 1/(1 - w)` is `u[n]` |
| D | exponent-sign variant | `sum x[n]*z**n` (`sign = +1`): `X_D(z) = X_A(1/z)` | annulus inverted | — |
| E | sampled | `z = e**(s*T)`: `X(e**(s*T)) = sum x_c(n*T) e**(-s*n*T)` | strip in `s`, `2*pi*i/T`-periodic | the Laplace transform of the impulse-sampled signal |

**Conversion.** Because every atom of the catalog is a rational, algebraic or elementary function of `z**(-1)`, conversion between A, C, D is the **syntactic substitution `z -> 1/w`** applied to the result expression, with the **annulus inverted** (`r_in' = 1/r_out`, `r_out' = 1/r_in`) and `incl_zero`/`incl_inf` exchanged. Conversion between bilateral and unilateral is **not a substitution**: `X_+ = Z{x*u}` is a different sequence unless `x` is causal; the registry returns a *re-plan* of `x[n]*u[n]` (rule `Unilateral Equals Bilateral For Causal Sequences`, P06.C01 #2 is the guard that makes it a no-op). Conversion A -> E replaces `z` by `e**(s*T)` and the annulus `abs(z) > R` by the half-plane `Re s > ln(R)/T`, with the periodic strip structure recorded (`ZstResult.region` keeps the annulus; the strip is emitted by the Laplace hand-off).

| Atom | `z -> 1/w` | Atom | `z -> 1/w` |
| :--- | :--- | :--- | :--- |
| `z**(-k)` | `w**k` | `1/(1 - a*z**(-1))` | `1/(1 - a*w)` |
| `z/(z - a)` | `1/(1 - a*w)` | `ln(1 - z**(-1))` | `ln(1 - w)` (principal branch, `branch = 1`) |
| `e**(a/z)` | `e**(a*w)` | `sqrt(1 - 4/z)` | `sqrt(1 - 4*w)` (principal branch) |
| `z**L` (up-sampled kernel) | `w**(-L)` | `(z - 1)**(-k)` | `(w/(1 - w))**k` |

*Checked*: the Fibonacci transform `F(z) = z/(z**2 - z - 1)` (row of P01.C02) becomes `F(w) = w/(1 - w - w**2)` under `z = 1/w` (algebra), and the series check at `z = 2.5` gives `sum_(n<80) F_n*z**(-n) = 0.9090909090909082` against the closed form `0.9090909090909091` (the difference is the truncation of the double-precision sum). **Default and inference.** The request convention is, in priority order: an explicit field (`ZstConfig.convention`, per-call argument; spelling **PENDING CONVENTION**), a convention annotation in `$eval` text (`Z_+{...}`, `Z{...}`), the callee's documented convention (`lfilter`/`filter`: causal, unilateral initial conditions, label B; generating-function helpers: label C), else **A**. A convention is **never inferred from numeric values**. Operands of one theorem must share a convention; mixed operands are converted first (`E16084` if an atom has no rule, e.g. a user-defined special function of `z`).

**Contour direction.** The inversion integrand is `X(z)*z**(n - 1)`; for label A the contour is the **positively oriented circle inside the ROC**; in label C the same circle is traversed in `w = 1/z` with the orientation reversed and `dz = -dw/w**2`. The residue hand-off (7.13) takes orientation and the pole-at-origin rule from the registry, never from the text of one catalog row.

---

## 7.3 `[TEC]` The property application engine: a rewrite system with termination

**Wrappers.** A sequence expression is parsed (Stage A/B) into a *property chain* around a core. Wrapper kinds and the catalog rules that implement them (forward leaf ordinals; `C:#i` is the 0-based position inside chapter `C`; inverse mirrors are the I:P01.C01 ordinals 0-9):

| Wrapper `P[g]` | Rewrite `Z[P[g]] -> Phi_P(Z[g])` (label A) | Forward leaf | Inverse leaf | ROC rule (7.7) |
| :--- | :--- | :-: | :-: | :--- |
| sum / constant | `a*X + b*Y` | 0, P03.C01:#0 | 0 | `contains ROC(x) intersect ROC(y)`, re-derived |
| delay `g[n - k]` (bilateral) | `z**(-k)*X` | 3, P03.C01:#1 | 5 | unchanged except `z = 0` / `z = inf` (hull shifts) |
| delay, unilateral `k = 1, 2` | `z**(-k)*X_+ + sum_(m=1..k) x[-m]*z**(m - k)` | 4, P06.C02:#0-1 | — | exterior; initial terms |
| advance, unilateral `k = 1, 2` | `z**k*X_+ - sum_(m=0..k-1) x[m]*z**(k - m)` | 5, P06.C02:#2-3 | — | exterior |
| advance, bilateral | `z**k*X` | P06.C02:#5 | 5 | hull shifts |
| scale `a**n*g` | `X(z/a)` | 6, P03.C01:#3 | 6 | `abs(a)*r_1 < abs(z) < abs(a)*r_2` |
| rotation `e**(i*w0*n)*g` | `X(e**(-i*w0)*z)` | P06.C02:#7 | derived | same annulus |
| cosine / sine modulation | `(X(e**(i*w0)*z) +- X(e**(-i*w0)*z))/2` (`/(2i)`) | P06.C02:#8-9 | derived | same annulus |
| alternating `(-1)**n*g` | `X(-z)` | P06.C02:#10 | derived | same annulus |
| reversal `g[-n]` | `X(1/z)` | 7, P06.C02:#11 (`g[k - n]`: `z**(-k)*X(1/z)`) | 7 | `1/r_2 < abs(z) < 1/r_1` |
| conjugation `conj(g)` | `conj(X(conj(z)))` | 8 | derived | same annulus |
| weight `n*g`, `n**k*g`, `p(n)*g` | `-z*dX/dz`, `(-z*d/dz)**k X`, `p(-z*d/dz) X` | 9, 10, P06.C02:#42 | 8 | same annulus |
| division `g[n]/n`, `/(n + k)`, `/(n + 1)` | `integral(z..inf) X(v)/v dv` and the `z**k` variants | P06.C02:#12-14 | I:P03.C01:#17-18 | same annulus (`Y(inf) = 0` fixes the constant) |
| falling factorial | `z**2*X'' + 2*z*X'`, general `w**k d**k X(1/w)/dw**k` | P06.C02:#15-16 | — | same annulus |
| accumulation `sum_(k<=n) g[k]` | `X/(1 - z**(-1))` | 11, P06.C02:#43 | — | `contains ROC intersect {abs(z) > 1}` |
| differences `nabla^k`, `Delta^k` | `(1 - z**(-1))**k*X`; unilateral `(z - 1)**k*X_+ - z*sum(...)` | 12, 13, P06.C02:#17-18 | — | same annulus (`z = 0` / `inf` may change) |
| convolution `g * h` | `X*Y` | 14, P03.C01:#5 | 9 | intersect |
| product `g h` | `(1/(2*pi*i)) oint X(v) Y(z/v) dv/v` | 15 | — | `r_1x*r_1y < abs(z) < r_2x*r_2y` |
| correlation / autocorrelation | `X(z)*conj(Y(1/conj(z)))`, `R_xx = X(z)*conj(X(1/conj(z)))` | P06.C02:#21-22 | — | `ROC(x)` intersect inverted `ROC(y)` |
| convolution power `g * ... * g` | `X**m` | P06.C02:#45 | I:P03.C02:#16 | `contains ROC(x)` |
| up-sampling `g[n/L]` | `X(z**L)` | P06.C02:#26 | I:P03.C01:#19 | `r_1**(1/L) < abs(z) < r_2**(1/L)` |
| down-sampling `g[M*n]` | `(1/M)*sum_(k=0..M-1) X(e**(-2*pi*i*k/M)*z**(1/M))` | P06.C02:#27 | I:P03.C01:#20 | `r_1**M < abs(z) < r_2**M` |
| binomial transform | `B(w) = A(w/(1 - w))/(1 - w)` | P06.C02:#19-20 | — | disc of convergence maps (series hand-off) |

Symmetry rules (P06.C01 #35-40) are **flag propagators**, not rewrites: real `x` => `X(conj(z)) = conj(X(z))` (poles/zeros in conjugate pairs); even `x[n] = x[-n]` => `X(z) = X(1/z)` (reciprocal pairs); odd => `X(1/z) = -X(z)`; conjugate-reversal `x*[-n] <-> X*(1/z*)`. They feed `ZstFlag` (`Real`, `Even`, `Odd`, `ConjSym`) and the symmetry stamp.

**Algorithm (deterministic normal form).**

```
transform(node, conv):                                        # returns ZstResult
    n <- canonicalize(node)                                   # merges nested wrappers: g[a*(b*n + c) + d] is rejected unless integer; x[n-k1][n-k2] -> x[n-(k1+k2)]
    if table_hit(n):  return instantiate(hit, conv)           # rung 1, with convention conversion (7.2) and ROC from the leaf guard
    for W in NORMAL_ORDER:                                    # sum, constant, shift, scale/rotation/modulation/alternation, reversal/conjugation,
        if outermost_wrapper(n) is W:                         #   weight/division/difference/accumulation, up/down-sampling, convolution/product
            children <- transform(child_i, conv) for each operand of W     # strictly smaller measure
            return compose(Phi_W, children)                   # includes ROC, hull, causality, flags (7.7)
    return Pass
```

**Termination and determinism.** With `d(n)` the number of wrapper nodes on the longest root-to-leaf path and `|n|` the node count, every rule replaces a node by calls on its operands, each strictly smaller in `(d, |n|)` lexicographic order (a shift loses one wrapper level, a product splits into two strictly smaller operands). There is **no duality rule**, hence no `F, F, F, ...` ping-pong to exclude (the Fourier engine needs its potential `Pi = 2*d + duality_budget`; here `Pi = d`). The loop is finite with at most `|n|` rule applications. **Confluence**: the wrappers are generators of a monoid acting on `(n, z)`: shifts `z**(-k)`, scalings `z -> z/a`, rotations (the unit-modulus subgroup of scalings), reversal `z -> 1/z` (an involution), sampling `z -> z**L`; any two applicable outermost wrappers give the same expression after canonicalisation (shift and scaling commute up to the factor `a**k`: `Z{a**n x[n-k]} = a**k z**(-k) X(z/a)`, which both orders produce), with the single exception that reversal and shift do not commute but compose into the rule `x[k - n] <-> z**(-k) X(1/z)`, recorded as one wrapper. The engine fixes `NORMAL_ORDER`, so the derivation and the **trail are unique** and independent of lane count.

*Worked chain* (Example B, section 17): `(1/3)**(n - 2) * cos(pi*(n - 2)/4) * u[n - 2]` is `delay-2( damped_cos )`: the outermost wrapper is the delay (rule 3), its operand is the table row `r**n*cos(w0*n)*u[n]` with `r = 1/3`, `w0 = pi/4` (rule P01.C02 trig row with scaling rule 6): two wrapper applications and one table hit.

---

## 7.4 `[TEC]` Pair lookup by regex flat line

Forward: the canonical sequence text (constants parameterised) is hashed (FNV-1a, 32 bit) and probed in the forward PHF; the leaf's `DomainGuard` (parameter guard **and ROC**) and convention label are then checked; the leaf's result program is instantiated with the bound constants and **converted** (7.2). Inverse: the canonical `(X text, ROC class)` is probed in the native inverse PHF, then in the reverse index of the forward tree (6.9). When the key probe fails but the head belongs to the fusion-trigger set, the flat line of the node is run through the `flat-*`/`chain-*` shards (6.4). Rules for the lookup:

- A leaf whose guard fails is **not** a hit: `a**n*u[n]` with `abs(a) >= 1` is still a pair (the ROC just moves outward: `abs(z) > abs(a) >= 1`, `unit_circle = 1`), but `a**abs(n)` with `abs(a) >= 1` has `empty = 1` (no annulus) and routes to `E16082`; `1/n*u[n - 1]` with a shifted index re-routes to the integration rows.
- **Constants are parameters**: `a`, `r`, `w0`, `k`, `N`, `T` are bound by the matcher; a leaf with a *literal* (`Fibonacci`, `Catalan`, `e**(a/z)`) matches that literal only.
- **Duplicates** (6.9: 16 shared `X(z)` texts) resolve by the ROC class, then branch scope and convention label; two duplicates that both fire and differ after conversion are reported as a catalog defect.
- **Cost**: `O(1)` per probe, at most three probes (forward, native inverse, reverse), the shard run only on fusion-trigger nodes.

---

## 7.5 `[TEC]` Composite recognition: products, convolutions, shifted/scaled/modulated forms, sums

The algorithm is the TEC's (7.5 of the Fourier engine: split sum, extract constants, merge algebra, peel wrappers in `NORMAL_ORDER` under `peel_budget`, record chain). Recognition cases (each is a `RegexFusion` family of 6.4, verified structurally):

| Case | Recognised as | Result |
| :--- | :--- | :--- |
| `catalog_x[n - k]` | delay chain | `z**(-k)*X(z)` (bilateral) or with initial-condition terms (unilateral); hull shifted |
| `a**n * x[n]` | scaling | `X(z/a)`; annulus times `abs(a)` |
| `cos(w0*n) * x[n]`, `sin(w0*n) * x[n]` | modulation | `(X(e**(i*w0)*z) +- X(e**(-i*w0)*z))/2` |
| `x[n] * x[n]` | square | closed rows when present; else the complex convolution on a circle |
| `x[n] * y[n]` (no marker) | product theorem | **closed rows** for geometric*geometric `(a*b)**n`, geometric*cosine (rotation of the pole pair), step*anything (restriction), window*anything (finite support); else the contour integral `(1/(2*pi*i)) oint X(v) Y(z/v) dv/v` via the residue engine (rung 14 of the forward direction), ROC product rule |
| `conv(x, y)`, `sum(x[k]*y[n-k], k)` | convolution theorem | `X(z)*Y(z)`; if the product is a table row or a rational function, the convolution **has a closed form**: the engine *evaluates convolutions by transforming* (`conv(a**n u, b**n u) = (a**(n+1) - b**(n+1))/(a - b) u[n]`) |
| `conv(x, x)` (equality marker) | square | `X(z)**2`; for `a**n*u[n]` the row `(n + 1)*a**n*u[n]` |
| `n**k * x[n]` | `z`-differentiation | `(-z*d/dz)**k X`, differentiation by the derivative GST (10.1) |
| `x[n] - x[n - 1]` | backward difference | `(1 - z**(-1))*X` |
| `add(K, K)`, `add(S, K)` | linearity | termwise; **no split** if the sum has no common annulus and a cancellation is not proven (7.6) |
| `sum_k x[n - k*N]` | periodic extension | `X(z)/(1 - z**(-N))` for causal `x` supported in one period |
| `x[n]*u[n]` | one-sided | catalog causal row if present; else unilateral transform of `x` (label B) |

The recogniser **never expands blindly**: `cos(w0*n) -> (e**(i*w0*n) + e**(-i*w0*n))/2` is used only when no `cos` row applies; products of sums are expanded only when an expansion creates a table hit (cost-checked, 9.2).

---

## 7.6 `[TEC]` Typing and legality: sequences, formal series, and the unit-circle boundary

**Result type.** A closed form on its annulus is `Function`. A transform with **no convergence claim** (`n!` two-sided, `n**n`, formal generating functions manipulated only algebraically) is `Series` in space `Formal`: it supports algebra (products, composition, `[w**n]` extraction) but **never evaluation**. A **DTFT of a non-summable sequence** (`u[n]`, `(-1)**n`, `e**(i*w0*n)`, constants) is a `Distribution` (a function plus Dirac combs in `w`, P06.C03 #6) and is produced by the **Fourier engine** (7.12); the ZST returns only the function part together with `unit_circle = 2` (poles on the circle).

**Operation legality** (the rule that prevents invented answers):

| Operation | Defined when | Otherwise |
| :--- | :--- | :--- |
| `x + y` (transform of a sum) | `ROC(x) intersect ROC(y)` non-empty, **or** a pole-zero cancellation proves a larger common region (7.7) | `E16082`: e.g. `2**n*u[n] + 0.5**n*u[-n-1]` has ROCs `abs(z) > 2` and `abs(z) < 0.5`, no common annulus: **no Z transform** |
| `x * y` (convolution) | `ROC(x) intersect ROC(y)` non-empty (cancellation may enlarge it) | `E16082`: the convolution sum diverges |
| `x . y` (pointwise product) | the annulus product `(r_1x*r_1y, r_2x*r_2y)` is non-empty (always for annuli with `r_1 < r_2`) | — |
| `X(z0)` evaluation | `z0` in the ROC | `E16085`: continuation of the algebraic `X` outside the ROC is **not** the transform (e.g. `1/(1 - 2*z**(-1))` at `z = 1` for the causal sequence `2**n*u[n]`) |
| `X(e**(i*w))` (DTFT as a function) | `unit_circle = 0` | boundary: Fourier engine with distributions; outside: `E16085` |
| `Z{x}` of a sequence with `empty = 1` | never | `E16082`: `x[n] = 1` for all `n`, `a**abs(n)` with `abs(a) >= 1`, `n!` for `n >= 0` (growth faster than any exponential) |
| unilateral shift with unspecified initial state | a state is declared or assumed zero by the `u[n]` guard | `E16084` if neither: the initial-condition terms of `Z_+{x[n - k]}` cannot be formed |

---

## 7.7 `[TEC]` Region and convergence tracking: annulus algebra, causality, uniqueness

**The space and growth.** For a sequence given in closed form the exponential order is decided by the limits hand-off (10.5): `R_c = limsup_(n->inf) abs(x[n])**(1/n)` and `1/R_a = limsup_(n->inf) abs(x[-n])**(1/n)` (Cauchy-Hadamard, P06.C01 #4); the ROC is `R_c < abs(z) < R_a` or empty. For a table row the annulus is the leaf guard. Existence condition (P06.C01 #30): `abs(x[n]) <= M*R**n` for `n >= 0` gives convergence for `abs(z) > R`; faster growth gives `empty = 1`.

**The support hull fixes `z = 0` and `z = inf`.** `incl_zero = (n_hi <= 0)` and `incl_inf = (n_lo >= 0)`. Consequences, all from the catalog: `delta[n - k]` has hull `[k, k]`: for `k > 0` the pole at `z = 0` excludes it (`abs(z) > 0`), for `k < 0` the term `z**(-k) = z**abs(k)` excludes `z = inf` (`abs(z) < inf`), for `k = 0` the transform `1` has the whole plane; `u[n + 2]` has hull `[-2, inf)`: ROC `abs(z) > 1` **without** `z = inf` (catalog: "two-sided support n >= -2, so z = inf is excluded"); a finite-duration sequence has the plane minus `0` iff `n_hi > 0` and minus `inf` iff `n_lo < 0` (P06.C01 #12). The time shift by `k` moves the hull to `[n_lo + k, n_hi + k]` and recomputes both flags; the radii are unchanged.

**Annulus algebra** (all rules are `[r_in, r_out]` interval arithmetic on the radii; boundary circles are decided separately, never assumed):

| Operation | Result annulus | Hull | Source |
| :--- | :--- | :--- | :--- |
| `a*x + b*y` | `ROC(x) intersect ROC(y)`, then enlarged by the cancellation rule below | union hull (convex) | P06.C01 #18 |
| `x * y` (convolution) | `ROC(x) intersect ROC(y)`, enlarged by cancellation | `[n_lo^x + n_lo^y, n_hi^x + n_hi^y]` | #19 |
| `x . y` (product) | `r_1x*r_1y < abs(z) < r_2x*r_2y` | intersection hull | #20 |
| `x[n - k]` | same radii; hull shifted (`z = 0`, `z = inf` recomputed) | shifted | #21 |
| `a**n * x[n]` | `abs(a)*r_1 < abs(z) < abs(a)*r_2` (scales the annulus; `a = 0` is `E16082`) | same | #22 |
| `x[-n]` | `1/r_2 < abs(z) < 1/r_1` (**inverts** it) | mirrored | #23 |
| `n*x[n]`, `x[n]/n` | same | same | #24 |
| `sum_(k<=n) x[k]` | `contains ROC(x) intersect {abs(z) > 1}` | `[n_lo, inf)` | #25 |
| `x[n/L]` (up) | `r_1**(1/L) < abs(z) < r_2**(1/L)` | `[L*n_lo, L*n_hi]` | #26 |
| `x[M*n]` (down) | `r_1**M < abs(z) < r_2**M` | `[ceil(n_lo/M), floor(n_hi/M)]` | #27 |
| `conj(x)`, `(-1)**n*x`, `e**(i*w0*n)*x` | same (rotation / reflection of the plane) | same | #28, P06.C02 #7, #10 |
| `x[n]` real, even | poles in conjugate / reciprocal pairs: the annulus is **symmetric under `r -> 1/r`** iff `x` is even (`r_1*r_2 = 1`) | symmetric | P06.C01 #35-36 |

*Checked numerically*: for `x[n] = 0.5**abs(n)` (ROC `0.5 < abs(z) < 2`) the scaled sequence `2**n*0.5**abs(n)` has the ROC `(1, 4)` and at `z = 2*e**(0.3i)` the direct two-sided sum and the closed form `X(z/2)` agree (`2.5452761279278384`); the unit circle is **on the boundary** (`unit_circle = 2`): the DTFT of the scaled sequence does not exist as a function. For the reversal `x[n] = 0.5**n*u[n]` the sequence `x[-n]` has `X(1/z) = 1/(1 - a*z)`, ROC `abs(z) < 2`, and at `z = 1.5` the sum `sum_m (a*z)**m` is `4.0` (closed `4.0`).

**Cancellation rule (sum, convolution).** The intersection is a lower bound; the engine recomputes the ROC from the **reduced** transform and the **sidedness** of the terms: right-sided result -> `abs(z) > max abs(pole of the reduced X)`; left-sided -> `abs(z) < min abs(pole)`; two-sided -> the annulus between the largest causal-pole magnitude and the smallest anti-causal-pole magnitude. Example (P06.C02 #6): `a**n*u[n] - a**n*u[n - 1] = delta[n]`; each term has `abs(z) > abs(a)` but the reduced sum is `1`: the whole plane.

**Causality classification** (output `ZstCausal`, from the hull and the annulus):

| Hull | Class | ROC shape | `z = 0`, `z = inf` |
| :--- | :--- | :--- | :--- |
| `n_lo >= 0`, `n_hi = inf` | `Causal` | exterior `abs(z) > r_1` | `inf` in, `0` out (pole) |
| `n_lo = -inf`, `n_hi <= 0` | `AntiCausal` | interior `abs(z) < r_2` | `0` in, `inf` out |
| `n_lo = -inf`, `n_hi = inf` | `TwoSided` | annulus | both out |
| finite `[n_lo, n_hi]` | `Finite` | plane minus `0` / `inf` as in the first paragraph | by hull |
| `n_lo < 0`, `n_hi = inf` | `RightSided` | exterior, `inf` excluded | `inf` out |
| `n_lo = -inf`, `n_hi > 0` | `LeftSided` | interior, `0` excluded | `0` out |
| `delta[n]` | `Entire` | all `z` | both in |

**Uniqueness requirement for inversion.** `X(z)` together with its ROC determines `x[n]` uniquely (P06.C01 #29); the algebraic `X` alone does not. An inverse request therefore carries `roc` (an annotation in `$eval` text, a `ZRoc` argument, or a causality assumption). **Rational `X` with no stated ROC** has `k + 1` candidate annuli when its poles (excluding `0`, `inf`) have `k` distinct magnitudes (P06.C01 #7) and the engine applies the `ZstRocPolicy`:

| Policy | Behaviour |
| :--- | :--- |
| `Require` (default for bilateral requests, strict mode) | `E16085` listing the `k + 1` candidates |
| `CausalDefault` (default for unilateral requests, label B) | the exterior annulus `abs(z) > max abs(p)` |
| `StableDefault` | the unique candidate containing `abs(z) = 1` when no pole lies on the circle (BIBO-stable choice: poles inside give causal terms, poles outside anti-causal terms); `E16085` if a pole is on the circle |
| `Enumerate` | one result per candidate, sorted by `r_in` (the "same `X`, different sequence" families of Z:P06.C04 and I:P03.C04) |

*Checked*: `X(z) = 1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1)))` has pole magnitudes `{0.5, 2}`, so **three** annuli; with `A_1 = 1/(1 - 2/0.5) = -1/3` (pole `0.5`) and `A_2 = 1/(1 - 0.5/2) = 4/3` (pole `2`): `abs(z) > 2` gives `x[n] = (-1/3)*0.5**n + (4/3)*2**n` for `n >= 0` (sum at `z = 3`: `3.6`, closed `3.6`); `0.5 < abs(z) < 2` gives `(-1/3)*0.5**n*u[n] - (4/3)*2**n*u[-n - 1]` (sum at `z = 1`: `-2.0`, closed `-2.0`; this is the one containing the unit circle: `StableDefault`); `abs(z) < 0.5` gives `(1/3)*0.5**n*u[-n - 1] - (4/3)*2**n*u[-n - 1]` (sum at `z = 0.25`: `0.142857`, closed `0.142857`). Poles on `abs(z) = 1` and the case "one real pole outside the unit circle with a stable choice" (I:P03.C03 #21) are decided here, not in the partial-fraction rung.

If no annulus is proven (the existence condition cannot be checked because a peer limit query is unavailable) the request is `E16082` or, in `strict` mode, `E16085`.

---
## 7.8 Initial / final value, Abel and Parseval guards

Every theorem of the catalog is a **guarded rewrite**: its hypotheses are decided before the value is returned, and a failed hypothesis is `E16082` with a `ProvenNone` stamp, never a formal value.

| Theorem (catalog) | Hypotheses decided by the ZST | Value | Peer used |
| :--- | :--- | :--- | :--- |
| Initial value (P01.C01 #16, P06.C02 #35-36) | `incl_inf = 1` (hull `n_lo >= 0`); for advanced sequences `x[-m] = lim z**(-m) X(z)` with `m = -n_lo` | `x[0] = lim_(z->inf) X(z)`; `x[k] = lim z**k (X - sum_(m<k) x[m] z**(-m))`; rational: first nonzero sample `x[N - M] = b_M/a_N` (I:P03.C01 #14) | limits |
| Final value (P01.C01 #17, P06.C02 #37-39) | causal / unilateral; **all poles of `(1 - z**(-1))*X(z)` strictly inside the unit circle** after cancelling the factor `1 - z**(-1)` against `X` (exact Schur-Cohn, 7.10) | `lim_(n->inf) x[n] = lim_(z->1) (1 - z**(-1)) X(z)`; step response of a stable causal `H`: `H(1)` | limits (non-rational) |
| Counterexample (P06.C02 #38) | a pole of `(1 - z**(-1))*X` on `abs(z) = 1` | `E16082`: `x[n] = (-1)**n*u[n]`, `(1 - z**(-1))*z/(z + 1) = (z - 1)/(z + 1)` has a pole at `-1`; the partial sums are `1, 0, 1, 0, 1, 0` (no limit) | — |
| Abel (P06.C02 #40) | `sum x[n]` converges | `X(1) = lim_(r->1-) sum x[n] r**n` along real `z > 1` | series |
| Tauber-Karamata (P06.C02 #41) | `x[n] >= 0` and `X(z) ~ 1/(1 - z**(-1))` | **asymptotic** `sum_(k<=n) x[k] ~ n` (exactness `Asymptotic`) | series |
| Evaluation at `z = 1`, `z = -1` (P06.C01 #43-44) | `1` and `-1` in the ROC (or Abel at the boundary) | `X(1) = sum x[n]`, `X(-1) = sum (-1)**n x[n]`, even/odd partial sums | — |
| Parseval on the unit circle (P06.C02 #23-24) | `unit_circle = 0` and `x in l2` (summability) | `sum abs(x[n])**2 = (1/(2*pi)) integral(-pi..pi) abs(X(e**(i*w)))**2 dw` | IST / Fourier |
| Correlation theorem (P06.C02 #21-22) | annulus intersect with the inverted region non-empty | `R_xy = X(z)*conj(Y(1/conj(z)))`; on `abs(z) = 1` `R_xx = abs(X)**2 >= 0` | — |

*Checked* (leaky integrator `x[n] = 0.8**n*u[n]`, `X(z) = 1/(1 - 0.8*z**(-1))`): initial value `lim X = 1 = x[0]`; DC gain `H(1) = 5.0`; the step response `s[n] = 5*(1 - 0.8**(n+1))` has `s[60] = 4.99999387` (difference `6.1e-6 = 5*0.8**61`) so the final value `5` is the limit; Parseval: `sum 0.8**(2n) = 1/(1 - 0.64) = 2.7777778` and the unit-circle integral `(1/(2*pi)) integral abs(X)**2` by the midpoint rule with `20000` panels gives `2.7777778` (agreement `1e-15`); the unit circle lies in the ROC `abs(z) > 0.8` (`unit_circle = 0`).

---

## 7.9 Difference equations from AST recurrences

**Detection (Stage A/C).** A loop (or a self-recursive function, 4.5) assigning `y[n] <- e` where `e` is an expression over `x[n - j]` and `y[n - k]` with **integer-constant offsets** and **coefficients free of `n`** defines a linear shift-invariant recurrence

```
y[n] + sum_(k=1..N) a_k*y[n - k] = sum_(k=0..M) b_k*x[n - k]          ->  ZstRecurrence { order_a = N, order_b = M, a_coef, b_coef, ... }
```

Classification: **LTI** (constant `a_k`, `b_k`): Z route. **Time-varying** (a coefficient depends on `n`, or on a loop-carried value): no transfer function; `time_varying = 1`, `Opaque` for the Z engine and offered to the sequences engine (holonomic recurrences). **Nonlinear** (`y[n-1]**2`, `max(0, ...)`): `linear = 0`, numeric only, or the sequences engine if it knows the family (Lindley recursion of P06.C09 is `max`: a Z-domain statement is not available). The detector accepts the machine-learning forms of P06.C12 verbatim (EMA `m = beta*m + (1 - beta)*g`, momentum `v = beta*v + g`, Adam moments, exponential schedules, accumulators).

**Transfer function.** `H(z) = B(z**(-1))/A(z**(-1))`, `ZRat` filled exactly (coefficient ring from the declared types: integer coefficients give `Z`, decimal literals are read as rationals `Q`, parameters give `QParam`), poles and zeros with multiplicities, `ord0` and `ord_inf` from the degree gap, first nonzero sample `n_lo = N - M` of a causal system (`b_M/a_N`).

**Unilateral solution with initial conditions** (the shift rule of 7.3 applied `N` times, *checked* below):

```
Y_+(z) * A(z**(-1))  =  B(z**(-1)) * X_+(z)  -  sum_(k=1..N) a_k * z**(-k) * sum_(m=1..k) y[-m] * z**m        (x causal)
```

*Checked* by direct simulation of the recurrence against the formula at `z = 2`: first order `y[n] - 0.5*y[n-1] = u[n]`, `y[-1] = 2`: `Y_+ = (1/(1 - z**(-1)) + 0.5*2)/(1 - 0.5*z**(-1))`, sum `4.0`, formula `4.0`; second order `y[n] - 0.9*y[n-1] + 0.2*y[n-2] = u[n]`, `y[-1] = 1.5`, `y[-2] = -0.7`: sum `5.566666667`, formula `5.566666667`. The natural response contains the poles of `H`, the forced response the poles of `X` (P06.C05 #28); a pole of `X` that cancels a pole of `H` is a resonance term `n*p**n` only if it is a double pole of `Y`.

**Who solves it.** The recurrence request is raced (12.1) between (a) **Z route**: transfer function, ROC from the sidedness, inversion by rungs 13-15 (exact, with ROC, causality, stability and IC terms) and (b) **sequences route**: `$struct: ZstRecurrenceRequest { u32 recurrence; u8 want; u64 tc; }` with `want` 0 closed form, 1 generating function, 2 both (**PENDING CONVENTION**; to be reconciled with [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md)) returning a closed form (`Binet` for distinct roots, `n*p**n` terms for repeated roots, holonomic closed forms) and the generating function. Both are verified by series recount (8.4); the first verified result wins by the rule of 12.6, ties go to the Z route because it carries ROC and stability. Constant-coefficient recurrences **without** forcing and with **symbolic** order go to the sequences engine only.

**Recognised filter classes** (P06.C05, P06.C12): each has a closed `H(z)` and pole/zero facts that the planner uses without solving: accumulator `1/(1 - z**(-1))` (pole at `1`: not BIBO stable), leaky integrator / EMA `alpha/(1 - (1 - alpha)*z**(-1))`, backward-difference differentiator `(1 - z**(-1))/T`, feedback comb `1/(1 - g*z**(-D))` with poles `abs(g)**(1/D)*e**(2*pi*i*k/D)`, notch `(1 - 2*cos(w0)*z**(-1) + z**(-2))/(1 - 2*R*cos(w0)*z**(-1) + R**2*z**(-2))` (3 dB width about `B = 2*(1 - R)`), first-order all-pass `(z**(-1) - conj(a))/(1 - a*z**(-1))` (unit magnitude on the circle), resonator, DC blocker. EMA with `beta = 0.9`: `H = (1 - beta)/(1 - beta*z**(-1))`, DC gain `1`, step response `1 - beta**(n+1)`, time constant `-1/ln(beta) = 9.4912` samples (`y[9] = 0.6513` is the first sample above `1 - 1/e = 0.6321`).

---

## 7.10 Stability decisions: pole location, Jury and Schur-Cohn

**Decision `ZstStab`** (BIBO): the unit circle lies in the ROC (P06.C01 #14-17): causal rational: all poles `abs(p) < 1`; anti-causal: all `abs(p) > 1`; two-sided: the annulus contains the circle. `Marginal`: poles on `abs(z) = 1` only and simple (bounded impulse response of a sinusoid, **not** BIBO: `u[n]` has a pole at `1` and maps bounded input to unbounded output); anything else with a pole on or outside the circle (causal) is `Unstable`. For state-space sequences `x[k+1] = A*x[k]` the criterion is `rho(A) < 1` (spectral radius, matrix-engine hand-off) or the Lyapunov (Stein) equation `A^T*P*A - P = -Q` with `P > 0` (P06.C05 #16-18).

**Exact algorithms (no root finding).** For `D(z) = z**N + a_1*z**(N-1) + ... + a_N` with coefficients in `Q` or `QParam` the engine runs the **Schur-Cohn step-down** on exact rationals:

```
k_N = a_N;   if abs(k_N) >= 1: stop (not Schur stable)
D_(m-1)(z) coefficients  c_i' = (c_i - k_m*c_(m-i)) / (1 - k_m**2)        (i = 0..m-1),  k_(m-1) = last coefficient of D_(m-1)
Schur stable  <=>  all abs(k_m) < 1;   a reflection coefficient with abs(k_m) = 1 stops the recursion and marks Marginal-candidate
```

with the **Jury table** as the cross-check (`D(1) > 0`, `(-1)**N*D(-1) > 0`, `abs(a_N) < a_0` and the reduced rows; the quadratic case of P06.C05 #10: `D(1) > 0`, `D(-1) > 0`, `abs(a_2) < 1`). The two tests are equivalent for real coefficients and the engine runs the cheaper (`O(N**2)` rational operations; for symbolic coefficients Jury yields **inequalities in the parameters**, which become the `DomainGuard` of the plan, e.g. `abs(a) < 1`). *Checked in exact `Fraction` arithmetic*: `D(z) = z**2 - (5/6)*z + 1/6` (poles `1/2`, `1/3`) gives `k_2 = 1/6`, `k_1 = (-5/6)/(1 + 1/6) = -5/7`: both below 1, stable; `D(z) = z**2 - (6/5)*z + 21/20` gives `k_2 = 21/20 > 1` (`k_1 = -24/41`): unstable (poles of modulus `sqrt(1.05) = 1.0247`). With floating coefficients the test returns `Unknown` when some `abs(k_m)` lies within `tol_stab` of `1` (target `1e-9`); the number of roots outside the circle, when requested, is obtained from the Jury sign sequence or a root-isolation hand-off, never from the `k_m` alone.

*Checked on a designed filter* (the second-order Butterworth of 7.11): `a_1 = -1.1429805`, `a_2 = 0.4128016`: `D(1) = 0.2698211`, `D(-1) = 2.5557821`, `abs(a_2) < 1`: stable; `k_2 = a_2 = 0.4128016`, `k_1 = a_1/(1 + a_2) = -0.8090170`; poles `0.5714903 +- 0.2935992i` of modulus `0.6424964 = sqrt(a_2)` (the modulus of a complex pair is `sqrt(a_2)`).

**Stability margins as plan outputs.** The result carries `ZstStab`, the distance of the nearest pole to the circle (`1 - max abs(p)`, exact or interval), and for a closed loop the **critical gain by Jury** (`1 + K*G(z)` first acquires a root on the circle at `z = 1`, `z = -1` or a conjugate pair: P06.C07 #51).

---

## 7.11 Digital filter structures and the mapping to the Laplace domain

**Structures** (`ZstForm`) and the model cost per output sample (*target* units: multiplications / additions / delays; `M` zeros, `N` poles):

| Form | Multiplications | Additions | Delays | Use |
| :--- | :-: | :-: | :-: | :--- |
| `Direct1` | `M + N + 1` | `M + N` | `M + N` | reference, FIR |
| `Direct2` (canonical) | `M + N + 1` | `M + N` | `max(M, N)` | low order |
| `Direct2T` | `M + N + 1` | `M + N` | `max(M, N)` | fixed-point friendly accumulation |
| `Cascade` (second-order sections) | `5*J` (`J = ceil(N/2)`) | `4*J` | `2*J` | default for order `>= 4`, clustered poles |
| `Parallel` | `4*J + 1` | `4*J` | `2*J` | PF form, independent modes |
| `LatticeFir` / `LatticeAllPole` | `2*M` / `2*N` | `2*M` / `2*N` | `M` / `N` | stability by `abs(k_m) < 1`, adaptive filters |
| `LatticeLadder` | `3*N + 1` | `2*N` | `N` | IIR with zeros |
| `Cic` | 0 (adders only) | `2*N_s` | `2*N_s` | decimation, multiplier-free |

Order 6 with six zeros: `Direct2` 13 multiplications, 12 additions, 6 delays; `Cascade` of three biquads 15 multiplications, 12 additions, 6 delays (the cascade costs two more multiplications and buys coefficient robustness).

**Structure choice by sensitivity.** The first-order pole sensitivity to a denominator coefficient is `dp_k/da_j = -p_k**(N - j)/prod_(l != k) (p_k - p_l)` (P06.C05 #68). The planner evaluates `S = max_k 1/prod_(l != k) abs(p_k - p_l)`. *Checked*: six poles `0.98*e**(+-i*theta)`, `theta in {0.05, 0.10, 0.15}`: `S = 7.4e4` for the direct form, but only `10.2` inside one conjugate pair of a section. Rounding the denominator coefficients to `10` fractional bits (step `2**-10`): the **direct form** moves the poles by up to `0.2474` and the largest pole has modulus **`1.2702` (unstable)**; at `14` bits it is still `1.1003` (unstable, displacement `0.1010`); the **cascade** of the three second-order sections quantised at the same step has displacement `0.0101` (`0.00042` at 14 bits) and largest modulus `0.9798` (stable). Rule: `Cascade` when `S > S_cascade` (target `1e3`) or when an exact stability guarantee under quantisation is requested; section pairing joins each pole pair with the nearest zero pair, ordering by increasing pole radius, scaling by `L_inf` (target policy).

**Lattice link (exact).** Step-up `A_m(z) = A_(m-1)(z) + k_m*z**(-m)*A_(m-1)(1/z)` (P06.C05 #62). *Checked*: the Butterworth reflection coefficients `k_1 = -0.8090170`, `k_2 = 0.4128016` rebuild `a_1 = k_1*(1 + k_2) = -1.1429805` and `a_2 = k_2`: identical to the bilinear design below.

**s-to-z maps** (`ZstMap`; the catalog chapter P06.C06 and P06.C03 #2-4). Exact formulas:

| Map | Rule | Frequency relation | Pole map | Notes |
| :--- | :--- | :--- | :--- | :--- |
| Bilinear (Tustin) | `s = (2/T)*(1 - z**(-1))/(1 + z**(-1))` | **warping** `W = (2/T)*tan(w/2)`, `w = 2*arctan(W*T/2)` | `z = (1 + p*T/2)/(1 - p*T/2)` | analog zeros at `s = inf` land at `z = -1` (factor `1 + z**(-1)`); left half-plane onto the disc; **pre-warp** the critical frequencies before the analog design |
| Impulse invariance | `h[n] = T*h_c(n*T)`; `H_c = sum A_k/(s - p_k)` gives `H(z) = sum A_k*T/(1 - e**(p_k*T)*z**(-1))` | `H(e**(i*w))` is the **aliased** sum (below) | `z = e**(p*T)`; zeros do **not** map | needs band-limited `H_c`; no warping |
| Step invariance (ZOH) | `H(z) = (1 - z**(-1)) * Z{step response of H_c sampled at n*T}` | — | `z = e**(p*T)` | exact for piecewise-constant input |
| First-order hold | `G(z) = ((z - 1)**2/(T*z)) Z{G(s)/s**2}` | — | `z = e**(p*T)` | predictive (non-causal) or delayed variant |
| Matched-Z | poles and finite zeros `s = q` to `z = e**(q*T)`; zeros at `inf` to `z = -1` (or omitted); gain matched at a reference frequency (DC) | — | `z = e**(p*T)` | no exact response match |
| Backward Euler | `s = (1 - z**(-1))/T`, `z = 1/(1 - s*T)` | — | left half-plane into the disc `abs(z - 1/2) < 1/2` | stable, poles squeezed to the origin |
| Forward Euler | `s = (z - 1)/T` | — | may map stable to unstable | stability guard, never default |

*Checked numerically* (all in pure Python): **bilinear with pre-warping, second-order Butterworth low-pass**, `w_c = 0.2*pi`, `K = tan(w_c/2) = 0.3249197`, `D_0 = 1 + sqrt(2)*K + K**2`: `b = K**2*(1, 2, 1)/D_0 = (0.0674553, 0.1349105, 0.0674553)`, `a_1 = 2*(K**2 - 1)/D_0 = -1.1429805`, `a_2 = (1 - sqrt(2)*K + K**2)/D_0 = 0.4128016`; `H(1) = 1.0000000` and `abs(H(e**(i*w_c)))**2 = 0.4999999999999994` (the half-power point is exact: the pre-warping works). **Warping with `T = 1 ms`**: the digital frequency `0.2*pi` (100 Hz) corresponds to the analog `W = 649.839` rad/s (`103.425` Hz); designing the analog filter at `W = 2*pi*100 = 628.319` without pre-warping lands the digital cutoff at `w = 2*arctan(W*T/2) = 0.608792` rad (`96.892` Hz instead of 100 Hz; shift `19.5` mrad). **Pole map**: the analog Butterworth poles `W_c*e**(+-3*i*pi/4) = -459.506 +- 459.506i` map to `0.5714903 +- 0.2935992i`, the poles of the digital design. **Impulse invariance**: `H_c = 1/(s + 100)`, `T = 1 ms`: `H(z) = T/(1 - e**(-0.1)*z**(-1))`, at `z = 1.2` the series sum and the closed form both `0.00406556`; the DC gain is `0.0105083` against the analog `0.01` (5.1 % high: aliasing of the tail). **The aliasing relation** (P06.C03 #1, Poisson link) `X(e**(s*T)) = (1/T) sum_k X_c(s - 2*pi*i*k/T)` holds with the `n = 0` sample weighted by half (the jump of `h_c` at 0): at `s = 300i`, `(1/T) sum_k H_c(s - 2*pi*i*k/T) = 1.0083695 - 2.9749751i` (symmetric sum over `abs(k) <= 2e5`) and `1/(1 - e**(-(s + a)*T)) - h_c(0)/2 = 1.0083695 - 2.9749750i` (difference `2.5e-8`, the truncation of the sum): the `-1/2` is exactly the term the naive relation misses. **Low-pass to high-pass** (`z**(-1) -> -(z**(-1) + alpha)/(1 + alpha*z**(-1))`, `alpha = -cos((w_p + w_c)/2)/cos((w_p - w_c)/2)`): prototype cutoff `w_p = 0.2*pi`, target `w_c = 0.4*pi` give `alpha = -0.6180340`; the point `z**(-1) = e**(-i*w_c)` maps to a unit-modulus value of angle `0.2*pi` (the prototype cutoff up to the conjugate symmetry of a real prototype).

**Bilinear exactness.** With integer or rational `T` and cutoff given as a rational multiple of `pi` the coefficients involve `tan` (algebraic only for special angles), so `ZstFilterPlan.ring` is `AlgNum` or `Float64`; the engine states which, and the **stability verdict** of the designed filter is taken on the *rounded* coefficients (quantised to the target word length), not on the ideal ones.

**Design-order and window rules from the catalog are formulas the planner evaluates**: Butterworth order `N >= log((10**(A_s/10) - 1)/(10**(A_p/10) - 1))/(2*log(W_s/W_p))` on the pre-warped frequencies, Kaiser order `M ~ (A - 8)/(2.285*Delta_w)`, window sidelobe/transition table (P06.C06 #14, #24-28), delegated for numeric evaluation to the functional-approximation tree (10.7).

---

## 7.12 Sampling relations to Fourier and Laplace: DTFT, DFT as samples

| Relation (catalog P06.C03) | Condition decided by the ZST | Result / hand-off |
| :--- | :--- | :--- |
| DTFT `X(e**(i*w)) = sum x[n]*e**(-i*w*n)` | `unit_circle = 0`; `2*pi`-periodic in `w` | `Dtft` requests of rational-exponential families are **answered here** (`z -> e**(i*w)` in the closed form); *checked*: `0.8**n*u[n]` at `w = 0.9` gives `0.7788864 - 0.9709299i` from the sum and from `1/(1 - 0.8*e**(-0.9i))` |
| DTFT of non-summable sequences (`u[n]`, `(-1)**n`, `e**(i*w0*n)`, constants) | `unit_circle = 2` | **Fourier engine** returns the distribution (`1/(1 - e**(-i*w)) + pi*sum_k delta(w - 2*pi*k)`, TEC typing 7.6 there); the ZST supplies the function part and the pole set |
| Inverse DTFT `x[n] = (1/(2*pi)) integral X(e**(i*w))*e**(i*w*n) dw` | `unit_circle = 0` | Laurent coefficient on the circle: rungs 13-15, or `Numeric` (7.16) with the aliasing bound |
| DFT as samples of `X(z)` | `x` supported on `0 <= n <= N - 1`: `X[k] = X(e**(2*pi*i*k/N))`; otherwise the DFT of the **`N`-periodic aliasing** `x_N[n] = sum_m x[n + m*N]` (P06.C03 #10) | `Dft` requests go to the **Fourier engine** with the finite-length facts attached (support hull, aliasing flag); *checked* `[1, 2, 3, 4]` gives `[10, -2 + 2i, -2, -2 - 2i]` |
| DFT on a circle of radius `r` | `X(r*e**(2*pi*i*k/N)) = DFT{x[n]*r**(-n)}[k]` | used for sequences not summable on the unit circle; the factor `r**(-n)` is exact for geometric kernels |
| Frequency sampling and reconstruction | finite `x`: `X(z) = ((1 - z**(-N))/N)*sum_(k=0..N-1) X[k]/(1 - e**(2*pi*i*k/N)*z**(-1))` | `FreqSampling` structure (7.11) |
| Chirp Z / Bluestein | `X_k = sum_(n<N) x[n]*A**(-n)*W**(n*k)` on a spiral | the CZT plan is built by the Fourier engine planner (Bluestein, `O((N + K) log (N + K))`); `Czt` requests keep the spiral in the plan |
| Goertzel (single bin) | `H_k(z) = 1/(1 - e**(i*2*pi*k/N)*z**(-1))`, recurrence `s[n] = x[n] + 2*cos(w_k)*s[n-1] - s[n-2]`, `X[k] = s[N] - e**(-i*w_k)*s[N-1]` after one extra zero-input step | chosen over the FFT when `K < c*log2(N)` bins are needed (Fourier 9.1); *checked* `N = 8`, `k = 1`: `abs(y - X) = 6.0e-16` |
| Laplace sampling `z = e**(s*T)` | left half-plane `Re s < 0` maps to `abs(z) < 1`, the axis to the unit circle, the right half-plane outside; `2*pi*i/T` periodicity | **Laplace engine** ([`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md)); the Poisson link with the half-weight of `x_c(0)` at a jump (7.11) |
| ZOH signal `x_h(t) = x[floor(t/T)]` | — | `L{x_h}(s) = ((1 - e**(-s*T))/s)*X(e**(s*T))` (P06.C03 #20), Laplace hand-off for the continuous-time statement |
| Generating function / Taylor / Laurent / Fourier-series / Mellin / Dirichlet / Newton links (P06.C03 #12-24) | formal or disc-of-convergence statements | GenFunc rung (7.17), series engine, Mellin engine ([`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md)) |

The Fourier engine owns the **numerical** side (FFT planning, windows, leakage, aliasing of samples of a continuous signal); the ZST owns the **ROC and rational structure** of the same objects. A request that sits on both sides (`fft` of the impulse response of a recursive filter) is split: the ZST produces `H(z)`, its ROC and `unit_circle`, the Fourier engine evaluates `H` on the grid.

---

## 7.13 Inverse ladder: table, series, partial fractions + residues, long division, numerical inversion

The inverse request `iztrans(X, z, n)` **always carries a selected annulus** (7.7). Entry: rung 1 (native inverse PHF, then reverse index with the ROC class), rungs 2-5 (mirrored properties: linearity, delay, `z`-scaling `X(z/a) -> a**n*x[n]`, `X(1/z) -> x[-n]`, `-z*dX/dz -> n*x[n]`, product -> convolution; I:P01.C01 #0, 5-9), then the cost-ordered group below.

**Rung 13 — partial fractions (rational `Rz`).** The engine writes `X = B/A`, takes the **normal form** `X(z) = z**(-k)*Y(z)` by pulling out delays and advances (pole/zero at the origin are *delays*, not poles: pitfall 5 of I:P03.C03), divides improper `Y` (the polynomial part inverts to finitely many `delta[n - j]`: pitfall 4), and expands in the **basis chosen by the cost model**: the `z**(-1)` form `sum A_j/(1 - p*z**(-1))**j` (no division by `z`, natural when the numerator has no free `z`) or the `z` form of `X(z)/z = sum C_j/(z - p)**j` (basis `z/(z - p)**j`; **the division by `z` is mandatory**, pitfall 2; `1/(z - a)` is *not* `z/(z - a)`, pitfall 1). The ROC then selects the sidedness of every pole term (pitfall 3): poles with `abs(p) <= r_in` give causal terms `A*p**n*u[n]` (`C(n + j - 1, j - 1)*p**n*u[n]` for order `j`), poles with `abs(p) >= r_out` anti-causal terms `-A*p**n*u[-n - 1]`. Complex-conjugate pairs combine to `2*abs(A)*r**n*cos(w0*n + arg A)*u[n]` (real sequences stay real; the quadratic with `b**2 < 4*c` is irreducible with `r = sqrt(c)`, `cos(w0) = -b/(2*sqrt(c))`). Decomposition itself is the partial-fractions engine's (10.4); the ZST owns the basis choice, the sidedness and the term mapping. Coefficients by cover-up `A_k = [(1 - p_k*z**(-1))*X]_(z = p_k)` or matching (I:P03.C03 #22-23); repeated poles by `C_j = F**(m-j)(p)/(m - j)!`.

**Rung 14 — residues.** `x[n] = sum over poles inside C of Res[X(z)*z**(n-1)]` (causal / two-sided, `n >= n_c`) or `-sum over poles outside C` (including `z = inf`); the two agree because the residues of a rational function sum to zero (I:P03.C01 #5, #10-12), so the engine **picks the side with fewer poles** (cost 9.2). The residue engine (10.3) is called once **per `n`-regime**, because the pole of `X(z)*z**(n-1)` at the origin exists only for `n <= 0` (order `1 - n` plus the order of `X` there; I:P03.C01 #8-9): after the delay extraction of rung 13 the main regime `n >= 1` has no origin residue and, for a proper causal `Y`, `x[n] = 0` for `n < 0` follows from `O(1/z**2)` at infinity (I:P03.C01 #13). The engine returns `x[n]` as a **piecewise expression with explicit regimes** (`n >= n_c`, `n < n_c`).

*Checked* (Example D): `X(z) = z/((z - 1/2)*(z - 1/3))`, ROC `abs(z) > 1/2`: PF `X = 6*z/(z - 1/2) - 6*z/(z - 1/3)`, `x[n] = 6*(0.5**n - (1/3)**n)*u[n]`; residues of `X*z**(n-1) = z**n/((z - 1/2)*(z - 1/3))` at `1/2` and `1/3` are `6*0.5**n` and `-6*(1/3)**n`; `x[3] = 0.5277778`.

**Rung 15 — series (long division, power series).** For the **first `L` samples** (the engine's cheapest answer) and for non-rational `Y`. Causal ROC: expand in `w = z**(-1)`; anti-causal: in `z`; two-sided: split into a part analytic outside the inner circle and a part analytic inside the outer circle and expand each (I:P03.C02 #0-4). Rational case is the recursion `x[n] = b_n - sum_(k=1..min(n, N)) a_k*x[n - k]` (`b_n = 0` beyond `M`), i.e. `x = T(A)**(-1)*b` with the lower-triangular Toeplitz matrix of `A`; cost `O(L*N)` exact operations, **the first `L` values are exact** (I:P03.C02 #22). The truncation order `L` is requested from the series engine (10.6): `SeriesRequest { expr = X(1/w), var = w, order = L }` with `L = (last index requested) + 1`, or a user-stated length; it returns the coefficient generator or the closed series row. Non-rational rows (I:P03.C02 #5-14): binomial `(1 + u)**s`, negative binomial `Gamma(n + s)*a**n/(Gamma(s)*n!)`, `-ln(1 - u) = sum u**n/n`, `e**u`, `sqrt(1 - 4*u)` (Catalan), `(1 - 4*u)**(-1/2)` (central binomial), Legendre/Chebyshev generating functions, arctangent, secant/tangent (Euler zigzag numbers), Bernoulli. *Checked*: `1/(1 - z**(-1) - z**(-2))` gives `1, 1, 2, 3, 5, 8, 13, 21, 34, 55`; the Example D recursion (`a_1 = -5/6`, `a_2 = 1/6`, `b_1 = 1`) gives `0, 1, 5/6, 19/36 = 0.52778`, the same `x[3]` as the residue route; Catalan `(1 - sqrt(1 - 4/z))/(2/z)` at `z = 6` sums to `1.267949192431` (closed form `1.267949192431`, `C_n = 1, 1, 2, 5, 14, 42, 132, 429`).

**Rung 17 — asymptotics** (only for an `Asymptotic` wish; exactness class `Asymptotic`, never mixed into `ExactRing`). Exponential growth `limsup abs(a_n)**(1/n) = 1/R` (Cauchy-Hadamard); simple dominant pole `a_n ~ c*zeta**(-n)`; algebraic singularity (Darboux / Flajolet-Odlyzko) `[w**n](1 - w/zeta)**(-alpha) ~ zeta**(-n)*n**(alpha - 1)/Gamma(alpha)`; square-root singularity `n**(-3/2)`; saddle point for entire functions; circle method for partitions. The engine records `asym_class` and the **form of the error** and checks the leading term against the exact coefficients computed by rung 15 for the first `L` values. *Checked*: `C(2n, n) ~ 4**n/sqrt(pi*n)` has ratio `0.9975032 = 1 - 1/(8*n) + ...` at `n = 50`; the Catalan numbers `C_n ~ 4**n/(sqrt(pi)*n**(3/2))` have ratio `0.9725658` at `n = 40`.

**Rung 19 — numerical inversion on a circle (aliasing control).** For a point set of `M` samples on `abs(z) = r` inside the ROC:

```
x~[n] = r**n * (1/M) * sum_(k=0..M-1) X(r*e**(2*pi*i*k/M)) * e**(2*pi*i*k*n/M)            (a DFT of M samples: Fourier engine kernel)
error  e[n] = x~[n] - x[n] = sum_(m != 0) x[n + m*M]*r**(-m*M)                              (aliasing; for a causal sequence only m >= 1)
```

If `abs(x[l]) <= C*R**l` and `r > R`: `abs(e[n]) <= C*R**n*(R/r)**M/(1 - (R/r)**M)`; the engine chooses `M >= ln(1/eps)/ln(r/R)` rounded up to a smooth length, and `r` slightly above `R` because the round-off amplification grows like `r**n` (I:P03.C06 #0-6; the Abate-Whitt scaling `rho/R = 10**(-gamma/(2*n))` of #8-10 is used for generating functions). Two-sided sequences return the **periodised** sequence `x_M[n] = sum_m x[n + m*M]*r**(-m*M)`, read in the window `-M/2 .. M/2 - 1`. *Checked* (`X = 1/(1 - 0.9*z**(-1))`, `R = 0.9`, `n = 5`, `r = 1`): `M = 64` error `6.970204e-4`, bound `6.970204e-4` (the bound is exact for `x = R**n`); target `eps = 1e-12` gives `M >= 262.25`, plan `M = 270 = 2*3**3*5` (smooth): error `2.6057e-13`, bound `2.6103e-13`; `M = 263`: `5.4545e-13` against `5.4575e-13`; `r = 1.05`, `M = 64`: `3.0665e-5` against `3.0665e-5`. Example D with `r = 0.8`, `M = 32`, `n = 3`: error `2.2041e-7`, which **is** the aliasing term `x[35]*0.8**(-32) + ...`. Stability warning (I:P03.C06 #16): a forward recursion for ROC `abs(z) > R` is numerically stable only if all poles satisfy `abs(p) <= 1`; for a two-sided stable inverse the engine runs the causal part forward and the anti-causal part backward.

**Result assembly and verification.** The sequence is assembled with the sidedness from the ROC, the support hull and causality are derived from the terms, and the result is stamped by the **series recount** of 8.4 plus the cheap necessary checks of I:P03.C03 #25-26: initial value `x[0] = lim X(z)`, final value (7.8), `sum x[n] = X(1)` when `1` is in the ROC, `sum (-1)**n x[n] = X(-1)`, `sum n*x[n] = -X'(1)`. Output presentation (`z`-form or `z**(-1)`-form, `delta` terms collected) is a flag; the result object is unique.

---

## 7.14 Multirate and polyphase identities

Rewrite identities (all with their ROC rule of 7.7) applied by rung 8 and by the cost planner. *Checked* on a random integer sequence of length 12 (seed 7) at `z = 0.9*e**(0.4i)` unless stated:

| Identity | Statement | Check |
| :--- | :--- | :--- |
| Down-sampling | `Y(z) = (1/M)*sum_(k=0..M-1) X(e**(-2*pi*i*k/M)*z**(1/M))`, ROC `r**M` | `M = 2`: `1.7376682 + 7.8594011i` both sides |
| Up-sampling | `x[n/L] <-> X(z**L)`, ROC `r**(1/L)`; `(down M)(up M) = identity` | structural |
| Polyphase (type I) | `X(z) = sum_(k<M) z**(-k)*X_k(z**M)`, `X_k = Z{x[M*n + k]}` | `M = 2`: `4.2102779 + 9.5991770i` both sides |
| Roots-of-unity filter | `sum_(k<M) X(W**k*z) = M*sum_n x[M*n]*z**(-M*n)` | `M = 3`: `-70.41948 - 94.59417i` both sides |
| Noble identity (decimation) | `(down M)` after a filter `H(z**M)` equals the filter `H(z)` after `(down M)` | `M = 2`, `h = (1, -2, 3, 1)`, `x` of length 12: both give `0, 1, -7, 16, -20, -1, 13, -15` (exact integers) |
| Noble identity (interpolation) | filter `H(z)` after `(up L)` equals `(up L)` after `H(z**L)` | by the same argument (dual) |
| ROC of down-sampling | `x[n] = a**n*u[n]`: `Y = 1/(1 - a**M*z**(-1))`, ROC `abs(z) > abs(a)**M` | `a = 0.7`, `M = 2`, `z = 1.3`: `1.6049383` both sides |
| Zero-order-hold / linear interpolation by `L` | `X(z**L)*(1 - z**(-L))/(1 - z**(-1))`; triangular kernel `(1/L)*(1 - z**L)*(1 - z**(-L))/((1 - z)*(1 - z**(-1)))`, non-causal by `L - 1` | rows P06.C02 #29-30 |
| Alias cancellation, perfect reconstruction | `G_0(z) = H_1(-z)`, `G_1(z) = -H_0(-z)`; conjugate-quadrature `H_1(z) = -z**(-(L-1))*H_0(-1/z)` | rows P06.C07 #15-18 |
| Half-band, CIC, Nyquist(`M`), lifting | `H(z) + H(-z) = 1`; `((1 - z**(-R*M))/(1 - z**(-1)))**N`; `p[M*n] = delta[n]`; predict/update factorisation | rows P06.C07, P06.C06 #36 |

**Rewrite for cost.** The planner moves a down-sampler *before* a filter whenever the filter is of the form `H(z**M)` (noble identity), and splits a decimating FIR of length `L` into `M` polyphase components: the direct form costs `L` multiplications per **input** sample (`L*M` per output sample), the polyphase form `L` per output sample (an `M`-fold saving, *target* model). Sample-rate conversion by `L/M` is `up L -> low-pass (gain L, cutoff min(pi/L, pi/M)) -> down M`, with the low-pass realised polyphase (P06.C07 #6). The aliasing facts are exact because the decimator ROC rule is: a decimated sequence has the **radius raised to the `M`-th power**, so a sequence whose ROC contained the unit circle keeps it, and an unstable system stays unstable.

---

## 7.15 Exact integer arithmetic for integer-coefficient filters

`ZstRing` (`Z`, `Q`, `GaussInt`, `QParam`, `AlgNum`, `Float64`) is chosen at plan time from the declared types of the coefficients: integer coefficients give `Z`, decimal literals `Q`, Gaussian-integer coefficients `GaussInt`, symbolic parameters `QParam` (rational functions in the parameters), roots outside `Q` an `AlgNum` handle (factor engine). On `Z`/`Q`: the transfer function, Jury/Schur-Cohn (7.10), long division (7.13), recurrence kernels and exact first-`L` samples are **bit-exact** (`ExactRing`); `ExactConv` is used for long integer convolutions through the Fourier engine's NTT + CRT with a bound check (Fourier 7.8, 9.2 there).

**Overflow policy.** For an integer recurrence with dominant pole modulus `rho` the number of bits grows like `n*log2(rho)`. The plan states the **safe index range** per word type: `i64` exact for `n <= n_max`, then `i128`, then big integers. *Checked* for the Fibonacci recurrence (`rho = 1.618`, `0.694` bit per step; transform `z/(z**2 - z - 1)`, `rho` outside the unit circle): `F_92 = 7540113804746346429` is the last value in `i64` (`F_93 = 12200160415121876738 > 2**63 - 1`), `i128` holds up to `F_184`. `F_90 = 2880067194370816120` needs 62 bits. **Floating point is not exact there**: `F_79 = 14472334024676221` is the first Fibonacci number above `2**53` (and odd, so not representable); the double recursion first differs from the correctly rounded `F_n` at `n = 82` and gives `F_90 = 2880067194370816000` (error `120`); the Binet closed form in doubles gives `2880067194370824704` (error `-8584`). A float plan for this request is therefore labelled `Float` with `err_bound` and **never** published as `ExactRing`.

**Exact stability.** Jury and Schur-Cohn on `Q` decide `abs(p) < 1` without root finding; the filter design maps (7.11) are exact on `Q(tan)` only for special angles, so the stability verdict of a designed filter is exact **for its quantised coefficients**. **Exact Gaussian-integer DFT samples** for `N = 4` follow Fourier 7.8; the ZST does not duplicate them.

---

## 7.16 Numeric fallback ladder with error control

| Level | Method | When | Error statement |
| :-: | :--- | :--- | :--- |
| N1 | **circle inversion** (7.13): DFT of `M` samples on `abs(z) = r` | symbolic `X` with a selected annulus and known growth `R` | aliasing bound `C*R**n*(R/r)**M/(1 - (R/r)**M)` (rigorous when `C`, `R` are proved by the limits hand-off, else `err_is_rigorous = 0`) |
| N2 | **Abate-Whitt** Fourier-series method for generating functions: `a_n ~ (1/(2*n*rho**n))*[A(rho) + (-1)**n*A(-rho)] + ...` with `rho/R = 10**(-gamma/(2*n))` | coefficients far out, `n` large | relative aliasing error about `10**(-gamma)`, round-off amplified by `rho**(-n)` |
| N3 | **CZT evaluation** of `X(z)` on an arc/spiral | frequency response zoom, pole/root search off the circle | Bluestein round-off model of the Fourier engine |
| N4 | **Pade from a series** (`x[0..p+q]` to `B/A`, Toeplitz system for `A`) | unknown rational structure from data (Prony, ARMA, Ho-Kalman, Kung realisations: I:P03.C09) | residual of the Toeplitz solve; the rational model is **labelled estimated**, never `ExactRing` |
| N5 | **Regularised inverse** (Wiener / Tikhonov / iterative Richardson-Lucy) | deconvolution and equalisation where `H` has zeros near the circle (I:P03.C09 #0-5, #26-28) | regulariser and residual travel with the result; `ZstRocPolicy` is `StableDefault` |

Numeric plans always carry `err_bound`, the sampling grid and the deterministic seed, and are flagged `Float`; they are never promoted to a closed form without a verified symbolic stamp.

---

## 7.17 Special families: generating functions, PGFs, multidimensional, machine-learning links

**Generating functions (rung 12; Z:P06.C09, P06.C10, I:P03.C07-C08).** The dictionary `A(w) = sum_(n>=0) a_n*w**n <-> Z_+{a}(z) = A(1/z)` with `abs(z) > R` the disc of convergence `abs(w) < 1/R`; exponential generating functions through `Z_+{a_n/n!}(z) = E(1/z)` and the Borel/Laplace link. A **PGF** `G_X(s) = E[s**X]` is `Z_+{p_k}(1/s)` (`Poisson(lam)`: `e**(lam*(z**(-1) - 1))`, ROC `abs(z) > 0`; `Binomial(N, p)`: `(1 - p + p*z**(-1))**N`; `Geometric(p)` on `k >= 1`: `p*z**(-1)/(1 - (1 - p)*z**(-1))`, ROC `abs(z) > 1 - p`); moments are derivatives at `s = 1` (`G'(1) = E[X]`, cumulant generating function `K(t) = ln G(e**t)`), thinning `G_X(1 - p + p*s)`, branching `G_n = f(G_(n-1))` (composition by the series engine). Combinatorial constructions (SEQ `1/(1 - A)`, MSET/PSET Euler transform, trees `B = w*(1 + B)**2` giving the Catalan numbers, Delannoy, Dyck and Schroeder paths, compositions, pattern-avoiding words, set partitions, walks `[(I - w*A)**(-1)]_(ij)`) are inverted through rungs 15-17 and the **Euler recursion** `n*b_n = sum_(k=1..n) c_k*b_(n-k)` (I:P03.C08 #22); Kronecker's theorem (rational OGF <=> linear recurrence <=> finite Hankel rank) decides whether a closed rational form exists. Coefficient asymptotics are `Asymptotic` results (rung 17).

**Multidimensional (Z:P06.C11).** `X(z_1, z_2) = sum x[n_1, n_2]*z_1**(-n_1)*z_2**(-n_2)`; the ROC is a **Reinhardt domain**: a set in `(abs(z_1), abs(z_2))` whose logarithmic image is convex. Separable sequences `x[n_1]*y[n_2]` factorise (`1/((1 - a*z_1**(-1))*(1 - b*z_2**(-1)))`, ROC `abs(z_1) > abs(a)`, `abs(z_2) > abs(b)`); the 2-D convolution theorem; recursive 2-D filters `B/A` (quadrant versus non-symmetric half-plane support, stability by the 2-D tests: delegated, **not** reduced to 1-D `Jury`); the 5-point Laplacian symbol. A `MultiD` request that is not separable and not rational in a table row goes to numerics with a 2-D circle-sampling plan.

**Machine-learning and optimisation links (Z:P06.C12).** The recurrences of optimisers and sequence layers are recognised filters (7.9): EMA/Adam moments (pole `beta`), heavy-ball momentum `V/G = 1/(1 - beta*z**(-1))`, learning-rate schedules as sequences (`eta_0*gamma**n*u[n]`: pole `gamma`; polynomial decay: finite-duration), weight averaging, state-space layers `x[n] = A_d*x[n-1] + B_d*u[n]` with ZOH discretisation `A_d = e**(A*Delta)` (stable iff every eigenvalue of `A` has `Re < 0`, since `abs(e**(Delta*lambda)) < 1`), and the gradient-propagation statement `dh[n]/dh[n-k] = lambda**k` for `h[n] = lambda*h[n-1] + x[n]` (vanishing for `abs(lambda) < 1`, exploding for `abs(lambda) > 1`: **the same unit-circle test**). The engine hands these facts to the GST and the backpropagation engine as stability / time-constant attributes of a `$cls` summary (11.1).

**Sampled activation functions (Z:P04, 318 `NAM` rows).** The plan for `Activation("<name>")` sampled at period `T` is the tag route of 5.4: piecewise-linear to the rational form with a double pole at `z = 1`, smooth to the Lerch/polylogarithm series, the rest to the CZT/FFT evaluation of the sampled sum; ROC `abs(z) > 1` for the monotone ramps, `abs(z) > 1` or the geometric rate of the activation's tail otherwise.

---
# 8. COMPOSITION, CONVENTIONS, REGIONS & VERIFICATION

## 8.1 Result composition over the tree

Results compose bottom-up through the property chain (7.3). For every node the engine keeps one `ZstResult`:

- **Closed form and ring.** The expression of `X(z)` (or `x[n]`), the coefficient ring (7.15) and the exactness class. A sum of results is `Symbolic`/`ExactRing` only if all terms are; one `Float` term makes the sum `Float`; an `Asymptotic` term makes the sum `Asymptotic` (the class is the **minimum** of the lattice `ExactRing > Symbolic > ExactConv > Float > Asymptotic`).
- **Region and hull.** `ZRoc` is computed by the algebra of 7.7 at each composition step and re-derived after cancellation; the *final* annulus of a plan is verified against the **pole set** (8.2).
- **Causality, symmetry flags, stability** propagate by the rules of 7.3 and 7.10 and are recomputed from the final hull and poles, not trusted from the parts.
- **Constants and parameters.** Constant factors leave the transform (linearity); a `Parameter` node keeps its guard (`abs(a) < 1`, `abs(a) < abs(z)`), accumulated by conjunction into `TecRegion.guard_nodes`; guards that the type system proves (`$param` ranges) are discharged at plan time, the rest become `ZT_ROC` run-time guards (12.5).
- **Trail.** `ZstStep` list in deterministic order; `status` records which rung applied, reduced, handed off or passed.

## 8.2 Regions, supports, analyticity (the ROC sanity check)

`X(z)` is holomorphic in the interior of its ROC, so **no pole lies in the ROC** (P06.C01 #6, #31) and for a rational `X` the radii `r_in`, `r_out` equal pole magnitudes (or `0`, `inf`). The ZST runs this as a structural check on every rational result *independently of the stamp*: `r_in = max {abs(p) : p a causal-side pole}` and `r_out = min {abs(p) : p an anti-causal-side pole}`; a mismatch between the sidedness of the sequence terms and the annulus (for example a term `a**n*u[n]` with `abs(a) > r_in`) rejects the result (`E16083` after the ladder continues). A rational `X` whose poles have `k` distinct magnitudes admits exactly `k + 1` regions (7.7); the number of regions is recorded so that a result cannot silently claim a region that is not one of them. Boundary circles are never assumed in or out: `boundary_in/out = 2` unless a conditional-convergence argument (Abel, Dirichlet test via the series engine) decides it.

## 8.3 Convention policy

`TecConfig.convention_policy` (**`Requested`** / **`Native`** / `Unitary`) means for the Z engine: `Requested` converts every row to the request's `ZConvention` before composition (default), `Native` keeps each row's convention and converts once at the end, `Unitary` is **not defined** for Z (no normalisation constant) and is read as `Requested`. Generating-function requests (label C) default to `Native` when all rows are label C.

## 8.4 `[TEC]` Verification stamps (soundness contract)

The contract and the stamp kinds are those of the Fourier engine 8.4 (a result leaves Stage E only with a stamp other than `Unverified`); the Z engine earns them as follows.

| Stamp | How it is earned for a Z result | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with guards **and ROC class** satisfied, constants bound, convention converted by 7.2 | catalog trust (the catalog is checked back by the build-time test 18.4) |
| `RoundTrip` | (a) forward results: the sequence is regenerated from the closed form **by a different rung** (series expansion of `X`, rung 15) and compared with the input sequence at `n_points = L` indices (`L` = 16 target, **all** indices of a finite hull); (b) inverse results: `Z{x}` is computed by the forward table with the **mirrored** property rules (never the reverse-index entry used to derive the result) and compared with `X` including the annulus; (c) when symbolic equality is inconclusive, `n_points` deterministic sample points `z_j` in the ROC (seed from node id and plan hash) compare the truncated sum with a geometric-tail bound against `X(z_j)` | proves invertibility on the selected region; **the series recount is exact on `Z`/`Q`** |
| `Parseval` | for `l2` sequences with `unit_circle = 0`: `sum abs(x[n])**2` versus `(1/(2*pi)) integral abs(X(e**(i*w)))**2 dw` (closed form or numeric by IST/Fourier); catches a wrong constant | energy consistency |
| `Quadrature` | `X(z_j) = sum x[n]*z_j**(-n)` at `n_points` points in the ROC by an independent summation (closed geometric tail, or Euler-Maclaurin) at the same tolerance | value correct to `err_bound` |
| `Symmetry` | reality / evenness flags agree (real `x` gives conjugate pole/zero pairs, even `x` gives reciprocal pairs); causality agrees with the annulus (exterior iff causal, 7.7); finite support agrees with the punctured plane; the ROC contains no pole (8.2) | cheap necessary condition; **never sufficient alone** |
| `Pairing` | not used (no Dirac distributions in the Z domain; unit-circle distributions are stamped by the Fourier engine) | — |
| `ProvenNone` | an `E16082` case with the cited reason (empty ROC, theorem hypothesis failed, no common annulus) | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

**Forward / inverse consistency checks** (the round-trip contract of the two-root tree): (1) `Z**(-1) Z x = x` for the selected annulus, all indices; (2) `Z Z**(-1) X = X` with the same annulus; (3) **idempotent conversion**: `A -> C -> A` (`z -> 1/w -> z`) returns the original text and annulus; (4) **sidedness consistency**: the sidedness of the sequence terms equals the sidedness implied by the annulus (8.2); (5) **uniqueness**: the same `X` with two different annuli must give two different sequences (this guards the `RFM` families of Z:P06.C04 and I:P03.C04: if they coincide the catalog row is defective); (6) **mirror integrity** at build time: every `MIR` leaf equals the forward row with the sides swapped (*computed*: 355 of the 367 rows of I:P02.C01 verbatim, 202 of the 235 rows of I:P03.C05 verbatim; the 12 non-verbatim rows of I:P02.C01 are activation rows whose names are cut, reported 5.4; the **359 ROC-cut rows are regenerated from the forward row**, 6.9); (7) **reverse-key uniqueness with the ROC class** (16 shared `X(z)` texts, 4 shared keys, 6.9): a reverse probe with several candidates must give equal results after conversion, else the engine returns the list (`Enumerate`) or a catalog defect is reported.

A **stamp failure** (series recount mismatch, Parseval defect, two summations disagreeing, sidedness/annulus mismatch) discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16083` (never in a wrong answer). Stamp checks are independent per result and run as parallel tasks. The checks used by the worked examples of section 17 all pass within the stated tolerance of each example.

## 8.5 Branch-, sign- and normalisation-sensitive identities

Identities valid only on a branch or under a convention are **guarded rewrites**: `sqrt(1 - 4/z)` (Catalan, `abs(z) > 4`) and `z/sqrt(z**2 - 2*x*z + 1)` (Legendre, `abs(z) > 1`) take the principal branch with `sqrt ~ 1`, respectively `sqrt ~ z`, as `z -> inf` (the catalog states the branch, `branch = 1`), and the conversion `z -> 1/w` (7.2) keeps the branch of the same function; `ln(1 - z**(-1))` (`-ln` is the transform of `1/n*u[n-1]`) is principal for `abs(z) > 1`; down-sampling by `M` sums over **all** `M`-th roots `z**(1/M)*e**(-2*pi*i*k/M)` so no root is chosen; `(1 + u)**s` for non-integer `s` uses the binomial series only for `abs(u) < 1`; `Gamma(n + s)/Gamma(s)` needs `s` not a non-positive integer. **Sequence conventions**: `u[n]` is `1` for `n >= 0` **including `n = 0`** (the Heaviside midpoint convention of the Fourier engine does not apply: sequences have no jump value); `-u[-n - 1]` starts at `n = -1`; `delta[n]` is the Kronecker delta, a function; `0**0 = 1` in `a**n` at `n = 0` for `a = 0` (the rows `delta[n - k]` take over). **The half-weight of `x_c(0)`** at a jump of `x_c` in the Poisson / impulse-sampling relation (7.11) is a convention-dependent term that the relation must carry. ROC inequalities are strict; a pole on a boundary circle does **not** belong to the ROC.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, CACHING

## 9.1 Plan-level optimizations

- **Memoized transform DAG**: results are cached by hash-cons id of `(sequence, variable, convention, ROC request, wish, tol)` in `ZstMemoCache` (L0 per-lane / L1 shared sharded); a repeated sub-transform reached from two parents is planned once. One closed form serves `Z{x}`, `Z{n*x} = -z*X'`, `Z{x[n-k]}` requests on the same `x`.
- **Recurrence kernels with fixed state**: a recognised LTI recurrence runs as one kernel with `max(M, N)` state words (`Direct2T` by default), not as a growing history buffer; coefficients and the exact/float ring are fixed at plan time; the kernel is streamable (`$yld`, 12.5).
- **Transform and delay elimination**: `Z**(-1){Z{x}}` with the same annulus is `x`; `x[n - j]` followed by `x[n + j]` cancels (hull permitting); the factor `z**(-k)` of a cascade is merged into one delay.
- **Cascade algebra**: `H_1(z)*H_2(z)` is one rational function `B_1*B_2/(A_1*A_2)` **after exact cancellation** (a common pole-zero pair is removed and the ROC re-derived, 7.7); the planner then chooses between the merged form and the cascade by the sensitivity rule of 7.11 (cancellation of nearly equal poles/zeros in floating point is never done).
- **Polyphase pruning and noble identities** (7.14): rate changes are moved to the cheap side; zero-stuffed taps are not multiplied.
- **First-`L`-samples folding**: constant inputs give the exact long-division prefix at compile time (`$comptime`, 4.3).
- **Shared circle-sampling plans**: inverse requests with the same `(r, M)` share one FFT plan and twiddle table (Fourier engine wisdom).
- **Hoisting and batching**: loop-invariant requests are hoisted (4.4); filters applied to many channels are one batched kernel.
- **Dead transform elimination**: a result that is unused, or whose region proves `x = 0` (empty hull), is removed.

## 9.2 Cost model and method dispatch

The planner estimates, per rung, `cost(r) = c_match(r) + P_pass(r) * (cost of the rest) + c_verify(r)`; the order of 7.1 is the default because `c_match` grows along it. Units are those of 9.4 (table probe 1, rung application 8, real flop `1/64`); an exact rational operation counts 8 real flops (*target*). Dispatch decisions that matter:

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| exact table hit, any wish | `Table` | `O(1)`, stamped `Tabulated` |
| symbolic or `Both` wish | full ladder | closed form required |
| inverse of rational `X`, closed form with symbolic `n` | PF (rung 13), residues (14) raced when the denominator degree `N >= 3` | PF is `O(N**2)` exact operations; residues cost `O(m)` derivatives per pole, **fewer poles on the chosen side** (7.13) |
| inverse of rational `X`, only samples `x[0..L-1]` needed | **series recursion (15)** | `O(L*N)` exact operations and no root finding; *model*: `2*N*L` real flops per `L` contiguous samples (`N = 2`, `L = 50`: `200` flops) |
| inverse, **isolated far** sample `x[n]`, `N` poles | closed form (13/14) with exponentiation by squaring | model: recursion `2*N*n` flops versus closed form `N*(2*ceil(log2 n) + 2)`: equal at `n = 3`; `n = 10**6`, `N = 2`: `4 000 000` versus `84` flops |
| inverse, **non-rational** `X` | series catalog (16) / series engine (15) | no PF exists; closed series rows |
| inverse with no closed form and many samples | circle inversion (19) with `M = ceil(ln(1/eps)/ln(r/R))` rounded to a smooth length | one FFT amortises `O(M log M)` over `M` outputs (Fourier engine plans) |
| asymptotic wish | rung 17, checked against rung 15 for the first `L` values | exactness `Asymptotic` |
| recurrence request | race: Z route (transfer function, ROC, stability) versus sequences engine (closed form) | Z route wins ties (carries ROC); sequences wins for non-constant or symbolic-order recurrences |
| stability only | exact Schur-Cohn / Jury on `Q` (7.10) | `O(N**2)`, no roots |
| `Design` | pre-warped bilinear by default; impulse invariance only for band-limited `H_c`; matched-Z on request | warping is exact, aliasing is not (7.11) |
| `Realize` | `Cascade` if sensitivity `S > S_cascade`, else `Direct2T`; `LatticeAllPole` when reflection-coefficient stability is demanded; `Polyphase` for rate changes | 7.11 table |
| convolution `conv(x, h)` | direct `L*M` versus FFT: **delegated to the Fourier engine cost model** (crossover at `L = 36` for `M = 1000`, 9.2 there); exact integers use `ExactConv` | one source of truth |
| integer inputs, exact result required | `ExactRing` kernel with a plan-time bit bound (7.15) | float plan labelled `Float` |
| unit-circle specialisation | `Dtft` of a rational-exponential family here; `Dft` / `Czt` / non-summable distributions to the Fourier engine | 7.12 |
| `E16082` proved | no search of the proved-negative space | negative stamp |

**Default budgets** (*target*, not measurements): the shared TEC budgets of 9.4 of the Fourier engine (ladder 256 rung applications, 5 ms planning wall time per request on a worker lane, `peel_budget` 16, `n_points` 16, `tol_stamp` 1e-9, `handoff_deadline` 50 ms) plus the Z budgets `series_len` 64 (default prefix length for the recount and for unspecified-length requests), `circle_eps` 1e-12, `exact_bits_max` 62 (use `i64` below, then `i128`, then big integers), `tol_stab` 1e-9 (floating-point reflection-coefficient decisions), `peel_poles_max` 64 (largest denominator degree factored by the PF engine without a cost check). Exceeding the *ladder or wall* budget raises `E16087` and leaves the numeric fallback available.

## 9.3 CSE, canonicalization and rewrite hygiene

Hash-consed sub-sequences are shared across requests. Before planning each sequence the **simplifier** performs only transform-preserving rewrites: constant folding, `a**n * b**n -> (a*b)**n`, `u[n - j]*u[n - k] -> u[n - max(j, k)]`, `delta[n - k]*x[n] -> x[k]*delta[n - k]`, power combination, **exact gcd cancellation** of common factors in rational `X(z)` (the ROC is re-derived afterwards and may grow, 7.7), merging nested shifts, `(-1)**n*(-1)**n -> 1`. Expansion (`cos -> exponentials`, products of sums) only when it creates a table hit. Every rewrite is **region-aware**: cancelling a factor `1 - a*z**(-1)` between numerator and denominator removes a pole and may enlarge the ROC, never shrink it; a rewrite never turns a sequence with a non-empty annulus into one with an empty annulus (`empty = 1`), and never changes the sidedness of a term.

## 9.4 `[TEC]` Transform cost units and budgets shared with the sibling engines

Used unchanged (table probe = 1; rung application = 8; real flop = `1/64`; `TecConfig` fields `ladder_budget`, `peel_budget`, `n_points`, `tol_stamp`, `duality_depth` (unused here: 0), `handoff_deadline_us`, `convention_policy`). The Z engine adds only its method budgets, named in 9.2 and held in `ZstConfig` (14): `series_len`, `circle_eps`, `exact_bits_max`, `tol_stab`, `peel_poles_max`, plus the **ROC policy** (`ZstRocPolicy`, 7.7).

---

# 10. CROSS-ENGINE HAND-OFFS

## 10.0 `[TEC]` The hand-off protocol

All hand-offs are **`$async` typed requests** answered through a `$handle`, using `TecHandoff` of the Fourier engine 10.0 unchanged (request id = content hash of the typed payload, deadline in `$tc`, peer tree SHA prefix for stale detection, `mandatory` flag). A reply after its deadline is ignored for this plan but kept in the memo cache. The peer numbers of `TecHandoff.engine` are: 0 Deriv, 1 PartialFractions, 2 Limits, 3 Series, 4 Integral, 5 Residue, 6 FuncApprox, 7 Solve, 8 FactorExpand, 9 Matrix, 10 Laplace, **11 Z (this engine)**, 12 Mellin, 13 Hankel, 14 Sequences; the Fourier engine is addressed through `TransformRequest` kind 1 / 2 (below).

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) |
| 3 | Series engine | [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), catalog [`series.md`](../../math/series/series.md) |
| 4 | Integral engine | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) |
| 5 | Residue engine | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../../math/functional-approx/functional-approx.md) |
| 10, 12, 13 | Sibling transforms | [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md); Fourier: [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) |
| 14 | Sequences engine | [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), catalog [`sequences.md`](../../math/sequences/sequences.md) |

## 10.1 Derivative GST: parameter derivatives, coefficient sensitivities, and the exact adjoint rules

**Direction 1 (ZST asks).** (a) `f'` of a *result expression* in `z` for the weight rule `Z{n*x} = -z*X'(z)` and the Newton / falling-factorial rules; (b) **parameter derivatives** of a closed-form transform; (c) coefficient sensitivities of recurrences. Wire types are the IST's `DerivRequest`/`DerivReply` ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.1).

**Parameter derivatives and the Leibniz certificate.** `d/dp Z{x[n; p]}(z) = Z{d x/dp}(z)` holds on a region where `d x/dp` is dominated by `C*R**n` uniformly in a neighbourhood of `p` and `abs(z) > R` (P06.C02 #47, termwise differentiation inside the ROC). The ZST reports the certificate to the GST (type as in the FST, 10.1 there; **PENDING CONVENTION** name `ZstLeibnizPlan { u32 inner_request; u8 conditions_ok; u8 certificate; }`, certificate `0` closed form differentiated directly, `1` dominated convergence with majorant, `2` none). *Checked*: `X(z; a) = 1/(1 - a*z**(-1))`, `dX/da = z**(-1)/(1 - a*z**(-1))**2 = Z{n*a**(n-1)*u[n]}`; at `a = 0.8`, `z = 1.2*e**(0.7i)` the closed form is `-1.0562074407 - 1.6538902723i`, the central difference of `X` in `a` gives `-1.0562074408 - 1.6538902723i` (difference `1.4e-10`) and the series `sum n*a**(n-1)*z**(-n)` gives `-1.0562074407 - 1.6538902723i`; certificate `1` with `R = abs(a) + delta`. **Design-parameter chain rule**: for the bilinear Butterworth design the GST differentiates through `tan`: `dK/dw_c = (1 + K**2)/2 = 0.5527864` at `w_c = 0.2*pi` (finite difference `0.5527864`), and every coefficient is a rational function of `K`.

**Direction 2 (the GST asks): the exact adjoint rules.** A Z-domain operator on finite data is **linear**, so the gradient through it is the adjoint operator applied to the cotangent. The cotangent convention and inner products are those of the Fourier engine 10.1 (`X_bar = dL/dRe X + i dL/dIm X`; real input: `x_bar = Re(A^H X_bar)`; `<a, b> = Re sum conj(a_k) b_k`). **Convention note**: the TEC core table calls the Z adjoint a "transposed Vandermonde"; under that convention it is the **conjugate-transposed** one (3.2, mismatch 6).

| # | Operator | Adjoint (exact) | Verified |
| :-: | :--- | :--- | :--- |
| 1 | finite Z transform at points `z_k`: `A[k,n] = z_k**(-n)`, `n = 0..N-1` | `A^H[n,k] = conj(z_k)**(-n)`: `x_bar = A^H*y_bar` (real `x`: real part) | `N = 16`, 7 points `0.9*e**(2*pi*i*k/7)`, complex vectors: `<Ax, y> = <x, A^H y> = -5.175960689 - 17.728008652i` (all printed digits equal) |
| 2 | Z on `abs(z) = 1` at `N` equispaced points (a DFT) | Fourier engine rule 2 (`F^H = N*s**2*F^(-1)`) | by reference |
| 3 | causal LTI filter `y = H*x` (lower-triangular Toeplitz matrix `T` of the truncated impulse response) | `T^H`: the **time-reversed filter**, `x_bar = reverse(filter(conj h, reverse(y_bar)))`; transfer function `conj(H(1/conj(z)))`; for rational `H = B/A` the adjoint is **anti-causal with the same coefficients** (run the recursion backward) | `N = 16`, `b = (0.3, 0.2, 0.1)`, `a = (1, -0.5, 0.2)`: `<Tx, y_bar> = 0.2909053019`, `<x, T^T y_bar> = 0.2909053019` |
| 4 | IIR coefficient gradients | `dy/db_k = (1/A) z**(-k) X`, `dy/da_k = -(1/A) z**(-k) Y`; with `g` the adjoint-filtered cotangent (rule 3): `b_bar_k = sum_n g[n]*x[n - k]`, `a_bar_k = -sum_n g[n]*y[n - k]` | finite difference of `y` in `a_1` against `-(1/A)(z**(-1) Y)`: maximum difference `7.6e-11` over 30 samples |
| 5 | delay by `k` / advance by `k` | advance by `k` / delay by `k` (shift-matrix transpose; the truncation window moves) | structural |
| 6 | up-sampler `up L` / down-sampler `down M` | `down L` / `up M` (exact adjoint pair; `(down)(up) = I`) | `L = 2`, `N = 8`: `-0.99133197 = -0.99133197` |
| 7 | geometric scaling `diag(a**n)` | the same diagonal (real `a`) or `diag(conj(a)**n)`; `a_bar = sum n*a**(n-1)*x[n]*y_bar[n]` | follows from 1 |
| 8 | time reversal | itself (permutation, orthogonal) | — |
| 9 | filter bank / polyphase network | the **transposed structure** (reverse every branch of the signal-flow graph, `Direct2` <-> `Direct2T`, analysis bank <-> synthesis bank with `H_k(1/z)`) | transposition theorem |
| 10 | state-space `x[k+1] = A*x[k] + B*u[k]`, `y = C*x + D*u` | costate recursion run backward, `lambda[k] = A^T*lambda[k+1] + C^T*y_bar[k]`; transfer `B^T (z**(-1) I - A^T)**(-1) C^T + D^T` | structural (matrix engine for `(zI - A)**(-1)`) |
| 11 | spectral multiplier through the Z domain on the circle | Fourier engine rule 6 | by reference |
| 12 | cascade `H_1*H_2` | cascade of the adjoints in reverse order | follows from 3 |

The adjoint plan is emitted as a `ZT_ADJOINT` op (12.5) pointing at the **same recurrence kernel with the reversed index order and the conjugated constants**, so a recursive-filter layer costs two kernel runs forward and two backward with no extra kernel code; the **stability of the adjoint equals the stability of the filter** (the poles of `H(1/z)` are the reciprocals, so a causal stable filter has an anti-causal stable adjoint: the backward recursion is stable by construction).

## 10.2 Integral engine: Parseval and product integrals, `TransformRequest` kinds 6 and 7

The IST ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) 10.5) hands integrals of Z-kernel shape to the ZST as `TransformRequest{kind = 6 (Z) or 7 (InvZ)}`; the ZST answers with `TransformReply{expr, strip_of_convergence}` where the "strip" is the annulus `ZRoc` (radii as the pair). In the other direction the ZST calls the IST for: (a) the integrals of the **Parseval stamp** `(1/(2*pi)) integral abs(X(e**(i*w)))**2 dw`; (b) the **complex-convolution integral** of the product theorem `(1/(2*pi*i)) oint X(v) Y(z/v) dv/v` when no closed row applies (usually through the residue engine instead); (c) the Cauchy contour integrals of the inversion formula on a circle. **Cycle guard**: the ZST never calls the IST for an integral that the IST produced from the ZST in the same plan (the `request_id` chain has depth 2).

## 10.3 Residue engine (contour inversion)

The ZST **owns the contour decision** (inside versus outside poles, the `n`-regime split, the ROC) and asks the residue engine only for poles and residues, using the Fourier engine's wire types ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) 10.3: `ResidueRequest`, `ResidueReply`):

```vetra
$struct: ResidueRequest { u32 f; u32 var; u8 contour; u32 param; u8 want; u64 tc; }
# f = X(z) * z**(n - 1) with z the variable and n a symbolic integer parameter; contour: 0 inside the circle abs(z) = r (poles with abs(p) < r), 1 outside (incl. z = inf)
# want = 1: individual (location, order, residue_expr) with n symbolic; the ZST calls once per n-regime (7.13) and per side
```

The poles of `X(z)*z**(n-1)` other than the origin do not depend on `n`, so **one request per side** gives residue expressions containing `p_k**n`; the origin is handled by the delay extraction of 7.13 and, for a non-causal or improper `X`, by one extra regime request. An essential singularity at `z = 0` (`e**(a/z)`) or at `z = inf` is not an isolated pole: the engine routes it to the **series** rung (Laurent coefficients, `a**n/n!*u[n]`, I:P03.C02 #8). Reply failures (`status != 0`) fall to rung 15 or numerics.

## 10.4 Partial-fractions engine (rational transforms)

`PfRequest` of the IST (`field` = rational / complex splitting field, `hermite_first = 0`, `want` = decomposition) plus the **basis option** (**PENDING CONVENTION** field `basis`: `0` = `z`-form on `X(z)/z`, `1` = `z**(-1)`-form). The ZST maps each returned term to a catalog row (`A/(1 - p*z**(-1))**j -> A*C(n + j - 1, j - 1)*p**n*u[n]`, `z/(z - p)**j -> C(n, j - 1)*p**(n - j + 1)*u[n]` with the ROC deciding the sidedness) and sums by linearity; the pitfalls of I:P03.C03 #1-5 (wrong basis, forgotten division by `z`, ROC ignored, improper fractions, poles at the origin) are **preconditions the ZST establishes before the call** (delay extraction, polynomial division) and **postconditions it checks after** (the sum of the terms reproduces `X` with the stated annulus: stamp `RoundTrip`). The partial-fractions engine's `Hermite` / `Rothstein-Trager` modes give the exact `Q` decomposition when roots are irrational (`AlgNum`, 7.15).

## 10.5 Limits engine (growth, initial/final values, removable points)

The ZST uses the limits engine ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md); wire types `LimitRequest`/`LimitReply`) for: (a) the **growth rates** `limsup abs(x[n])**(1/n)` and `limsup abs(x[-n])**(1/n)` that give the annulus of a non-table sequence (Cauchy-Hadamard, 7.7); (b) the **initial value** `lim_(z->inf) z**k*(X - ...)` and the **final value** `lim_(z->1) (1 - z**(-1))*X(z)` (7.8; the hypotheses are decided by the ZST, the limit value by the peer); (c) pole orders at `z = 0` and `z = inf` of non-rational `X`; (d) decay of `x[n]` (summability, `l1`/`l2` membership for the unit-circle and Parseval guards); (e) removable singularities (`(z**N - 1)/(z - 1)`); (f) the Abel limit `lim_(r->1-) sum x[n]*r**n` and the Tauberian comparison.

## 10.6 Series and sequences engines

([`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md)) Uses: (a) **power-series expansion of `X(1/w)`** to a stated order `L` (the truncation order of rung 15; wire type `SeriesRequest`, 7.13) and the closed series rows; (b) **radii of convergence** and the conditional-convergence decision on a boundary circle; (c) **geometric and polynomial-geometric sums** `sum a**n*z**(-n)` and finite sums (closed forms of `Rational` rung 9) and the Euler transform; (d) the **recurrence request** `ZstRecurrenceRequest` of 7.9 (closed forms by Binet, characteristic roots, holonomic recurrences) and the **generating-function algebra** (composition, Hadamard product, Lagrange inversion for `B = w*(1 + B)**2`); (e) coefficient asymptotics (Darboux, transfer, saddle point: rung 17); (f) the **Euler-Maclaurin / Abel / Dirichlet** machinery for summation on a boundary circle. The sequences engine receives **recurrence definitions detected in code** (7.9) and is the owner of closed forms of nonlinear or index-dependent recurrences; the ZST owns everything that has a transfer function.

## 10.7 Functional-approximation tree (numeric methods, regularised inversion)

The numeric rules of 7.16 are owned by the functional-approximation tree ([`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)). The ZST uses the IST's `QuadRequest`/`QuadReply` for the Parseval integral and two Z-specific requests (**PENDING CONVENTION** names, in the style of the FST's `FstGridRequest`/`FstRegularRequest`):

```vetra
$struct: ZstGridRequest {       # N1 / N2: choose radius r and sample count M for circle inversion
    u32 kernel;                 # evaluable X(z) (a plan handle)
    f64 growth_R; f64 c_bound;  # |x[l]| <= C*R**l proved by the limits hand-off (c_bound = 0: unknown)
    f64 n_max; f64 tol_abs; f64 tol_rel;      # largest index needed and the ERROR TARGET
    u8  two_sided;              # 1: periodised result, window -M/2 .. M/2 - 1
}
$struct: ZstRegularRequest {    # N5: Wiener / Tikhonov / iterative deconvolution and equalisation
    u32 forward_op;             # the filter plan H(z)
    u32 data; f64 lambda;       # lambda = 0: the peer selects it (discrepancy), deterministic seed
    u8  rule;                   # 0 Tikhonov, 1 Wiener (noise-to-signal ratio), 2 Richardson-Lucy, 3 truncated SVD on the Toeplitz operator
    u64 seed;
}
```

Replies carry the estimate, the error estimate, the evaluations used and `rigorous`. The ZST owns the **target** (`tol_*`), the **growth data** and the **independent verification** (a second method of a different family: series recount versus circle inversion). Minimax/equiripple and window design numerics (Kaiser, Remez order estimates of P06.C06) are the same tree's rows; the ZST supplies the pre-warped specification.

## 10.8 Sibling transform engines (Laplace, Fourier, Mellin, Hankel)

All four share the TEC (3.2); the relations used by the ZST:

| Sibling | Relation | Direction |
| :--- | :--- | :--- |
| **Laplace** ([`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md)) | `z = e**(s*T)` sampling relation and its Poisson form (7.11-7.12); the s-to-z **maps** (bilinear, impulse/step invariance, matched-Z) take an analog `H_c(s)` **from** the Laplace engine (poles, residues, `H_c(s)/s` inversion for step invariance) and return `H(z)`; ZOH signal `L{x_h} = ((1 - e**(-s*T))/s)*X(e**(s*T))` | both ways: the ZST asks Laplace for `H_c(s)` poles/residues and the step response; Laplace asks the ZST for the sampled transform of `f(n*T)*u[n]` |
| **Fourier** ([`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md)) | `DTFT(x)(w) = X(e**(i*w))` iff `unit_circle = 0`; the inverse DTFT is the Laurent coefficient on `abs(z) = 1`; DFT = samples; CZT/Goertzel; non-summable sequences give distributions | the Fourier engine delegates `Dtft` requests of rational-exponential families to the ZST (its 10.8); the ZST delegates `Dft`/`Czt`/FFT planning, windows, leakage, distributions to the FST |
| **Mellin** ([`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md)) | Ramanujan master theorem: `f(t) = sum_k phi(k)*(-t)**k/k!` has Mellin transform `Gamma(s)*phi(-s)`; Hadamard product <-> Mellin convolution (P06.C03 #17-18); Dirichlet-series link | ZST asks Mellin for the integral transform of a generating function; Mellin asks the ZST for the coefficient sequence's transform |
| **Hankel** ([`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md)) | no direct relation; radial 2-D sequences reduce through the Fourier radial path | none planned |

Wire types are the IST's `TransformRequest`/`TransformReply` (kinds 0 Laplace, 1 Fourier, 2 InvFourier, 3 InvLaplace, 4 Mellin, 5 Hankel, **6 Z, 7 InvZ**); the ZST answers kinds 6 and 7 and is the caller for 0-5. Cycle guard: `request_id` chains of depth 2.

## 10.9 Secondary peers

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of a predicate / of the denominator on the circle | breakpoints of piecewise sequences, real roots at `abs(z) = 1` (marginal poles), phase-matching of the pole angles of the Butterworth family |
| Factor/expand engine | factorisation over `Q(params)` (cyclotomic factors of `z**N - 1`, palindromic unit-circle factors for the marginal case of Schur-Cohn), completing the square for quadratics | the PF denominator over `Q`, `AlgNum` handles, expansions that create table hits |
| Matrix engine | resolvent `z*(z*I - A)**(-1)`, spectral radius, Lyapunov / Stein equation, Toeplitz/Hankel structure and rank (Kronecker, Ho-Kalman, Kung), minimal realisation | state-space sequences (Z:P05.C01, P06.C05, I:P03.C09), stability, McMillan degree |

---
# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `zst_summary(def_id, typed_ast_hash, fwd_tree_sha, inv_tree_sha)`. A callee used as a sequence is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; **a recursive SCC is first tried as a recurrence** (4.5, 7.9): success turns the function into a closed sequence; failure leaves `Opaque` and the summary reaches a fixed point on `depends_on_param` (monotone, finite lattice).
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's ZST, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; a **forward or inverse tree epoch/SHA change** (new or patched rule) invalidates exactly the ZSTs that used a changed leaf (the ZST records `rule` ordinals; the patch lists retired ordinals); a **peer SHA change** invalidates the plans that used that peer's rules; a change of the **default convention**, of the **ROC policy** or of the **coefficient-ring defaults** invalidates all plans keyed with the old value.
- **Cache keys** include both tree SHA-256 values and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one ZST per instantiation (a filter generic over its coefficient type gets one plan per ring: `Z`, `Q`, `Float64`); rule programs are shared through the trees' hash-consing; circle-sampling plans per `(r, M)`.
- **Stale numeric results**: a plan that fell to circle inversion or a regularised solve records its radius, `M`, tolerance and seed; changing any of them invalidates only that plan.

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # requests, recurrences, depends_on_param, plan handles
    ClassZstSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params,
                           H: the transfer function if the class is an LTI recurrence, with poles, ROC, stability, time constant }
for each $ppl P:
    stages = P.stage_list
    for each maximal run of LTI stages  H_1 -> H_2 -> ... -> H_k  (filters, rate changers):
        build one CascadeOperator { H = prod H_j (exact cancellation, 9.1), ROC = intersect, rate plan (noble identities), form choice (7.11) }
```

- **LTI classes** (a digital filter with coefficients as `$param`): the class summary records the closed-form `H(z)`, its pole/zero set, ROC, causality, `ZstStab`, the distance of the nearest pole to the circle, and the analytic parameter derivatives (10.1) rather than differentiating a numeric kernel; the **adjoint** of the filtering method is the time-reversed filter of rule 3 of 10.1. Stability guards of the class (`abs(a) < 1`) are exported as the class invariant, discharged when constructors are called with constants.
- **Optimiser / momentum / EMA classes** (P06.C12): the state update `m = beta*m + (1 - beta)*g` is a first-order IIR section; the summary exports `beta`'s pole, the DC gain `1` and the time constant `-1/ln(beta)`, which the backpropagation engine and learning-rate schedulers use at compile time.
- **PGF-carrying random-variable classes**: `pgf` method closed forms (7.17), moments as derivatives at `z = 1`.
- **Cascades across calls**: `H_2(H_1(x))` split over several functions is merged when the summaries show a rational `H_1`, `H_2` with a common sampling rate; **round-trip elimination across calls** (`Z**(-1)` of `Z` with the same annulus) is cancelled the same way.
- **Multirate classes**: noble-identity rewrites across method boundaries when both stages are summarised.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `zst_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `zst_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `zst_region` | `(request_id)` | matched sequence | no |
| `zst_rung[k]` | `(request_id, technique, attempt)` | region; sub-request results | no |
| `zst_convert` | `(leaf, from_conv, to_conv)` | matched leaf | no (pure, memoised) |
| `zst_stability` | `(denominator_hash, ring)` | transfer function | no (pure, exact, cached) |
| `zst_filter_plan` | `(H_hash, form, map, ring, word_length)` | transfer function | no (pure, cached) |
| `zst_handoff[e]` | `TecHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `zst_verify` | `(result_id)` | result; opposite-direction plan / series recount | no |
| `zst_summary` | `(def_id, tree_shas)` | callee summaries (`$handle`) | no |
| `zst_plan` | `(def_id, request, wish, tol, convention, roc_policy, O)` | verified results | no |
| `zst_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. `PartialFractions` and `Residue` on a rational transform, or the Z route and the sequences route of a recurrence) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache. Independent **terms of a sum**, independent **sections of a cascade** and independent **dimensions of a multi-D transform** are independent tasks.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per pair of tree SHAs |
| Circle-sampling plan / twiddle publish | 1 atomic release store | once per `(r, M)` (shared with the Fourier wisdom) |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

As in the FST (12.3 there): every call carries a `$tc` coordinate; independent requests advance without global barriers; matching lanes are `2^k`, each with a private regex `Cache`; compile-side work obeys the host engines' background budget (<= 15 % for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold; a bounded MPSC ring feeds the build lanes and backpressure surfaces as `E16087` with `queue_full` detail; hand-off tasks use their own bounded ring per peer. Exact stability and filter-plan tasks are single-flight per key.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST); a hot reload, REPL redefinition, tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains. A recurrence kernel with **live state** (a running filter) keeps its state buffer valid across a replan only when the new plan declares the same structure and ring; otherwise the state is converted by the plan's `state_map` (rebuilt from the last `max(M, N)` outputs/inputs, exact in `ExactRing`) or the stream restarts at the next block boundary (documented in the plan).

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **Tier-1 generic path** (direct recurrence in `Direct1` order with exact or float arithmetic, long-division series for an inverse) while the optimised plan compiles; it never blocks the executing routine.
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `ZT_*` opcode group in the **extended `u16` block `0x0100..0x010F`** (**PENDING CONVENTION**: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`; the GST proposes `0x70..0x7F`, the IST `0x80..0x8F`, limits `0x90..0x9F`, series `0xA0..0xAF`, residues `0xB0..0xBF`, partial fractions `0xC0..0xCF`, sequences `0xD0..0xDF`, Fourier `0xE0..0xEF`, Laplace `0xF0..0xFF`; this spec takes `0x0100..0x010F`; Mellin `0x0110..0x011F`, Hankel `0x0120..0x012F`, functional approximation `0x0130..0x013F`). The `u16` encoding (an escape prefix before the 16-bit opcode) is **PENDING CONVENTION** (open item 2 of 18.6).

| Opcode | Name | Meaning |
| :-: | :--- | :--- |
| `0x0100` | `ZT_EVAL_CLOSED` | evaluate a closed-form transform or sequence program (with ROC check on `z`) |
| `0x0101` | `ZT_CONV` | convention remap (`z <-> w = 1/z`, side, `T`) applied to a program |
| `0x0102` | `ZT_PROP` | property chain step (delay, scale, reversal, weight, difference) |
| `0x0103` | `ZT_ROC` | annulus operation / guard: intersect, scale, invert, membership test of `z` (deopt on failure) |
| `0x0104` | `ZT_SERIES` | power-series / long-division recursion kernel (`x[n] = b_n - sum a_k x[n-k]`, exact or float) |
| `0x0105` | `ZT_PF_RES` | partial-fraction / residue term assembler with ROC sidedness (piecewise in `n`) |
| `0x0106` | `ZT_RECUR` | recurrence / IIR-FIR kernel (`Direct1`, `Direct2`, `Direct2T`), stateful, streamable |
| `0x0107` | `ZT_BIQUAD` | cascaded second-order sections kernel (SOS table) |
| `0x0108` | `ZT_LATTICE` | lattice / lattice-ladder kernel with reflection coefficients |
| `0x0109` | `ZT_STAB` | Jury / Schur-Cohn stability decision (exact or interval) |
| `0x010A` | `ZT_MAP_S2Z` | s-to-z map (bilinear with pre-warp, impulse/step invariance, matched-Z, lowpass-to-highpass) |
| `0x010B` | `ZT_POLY` | multirate / polyphase kernel (up/down-sampling, noble identities, CIC) |
| `0x010C` | `ZT_NUM_INV` | circle / FFT inversion with the aliasing guard (7.13) and CZT / Goertzel stages |
| `0x010D` | `ZT_ADJOINT` | adjoint plan entry (10.1): reversed index order, conjugated constants |
| `0x010E` | `ZT_STAMP` | series recount / round trip / Parseval check (debug and strict builds) |
| `0x010F` | `ZT_EXACT` | exact-ring operation group (big-integer / rational / Gaussian-integer step with the overflow bound of 7.15) |

- **Tier-2**: stencils for `ZT_RECUR` (`Direct2T` inner loops with fixed order `N <= 8`, copy-and-patch with the coefficients patched in), `ZT_BIQUAD`, `ZT_POLY` decimators.
- **Tier-3**: closed forms enter the sea-of-nodes graph (vectorisation across channels and across independent sections, LICM of coefficient tables, strength reduction of `p**n` by repeated multiplication); cascades are fused (11.1).
- **Deopt**: a guard that fails (`ZT_ROC`: `z` outside the ROC, a run-time parameter violating `abs(a) < 1`, `ZT_EXACT`: the bit bound exceeded, an unstable recurrence under a plan that assumed stability) raises `$deopt` to Tier-1, which evaluates with the safe plan (wider integer type, or the series route, or an `E16085` result); the plan is re-specialised in the background.

## 12.6 Determinism

ZST node numbering is the AST id; region dense indices are assigned in post-order; sets (poles, zeros, candidate annuli) are emitted in sorted order (by modulus, then argument, then handle); regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `ZstTechnique` value among *verified* results, then smallest expression node count, then hash-cons id), never by completion order; spot-check points, circle sample points and Monte Carlo streams come from a **deterministic PRNG seeded by (node id, plan hash)**. **Filter kernels are bit-reproducible**: the summation order inside each recurrence step is fixed, parallelism only across independent channels/sections/blocks (never reordering a floating-point reduction), exact plans are order-independent by construction, and circle-sampling plans use the Fourier engine's bit-reproducible FFT plans, so results do not depend on lane count. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, FILTER KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, [z or n]) -> value` (closed form evaluated, or a kernel) with its **convention label**, **annulus**, causality, exactness and (for `Symbolic` wishes) the expression handle; a recurrence is a streaming kernel object with `step(x) -> y` and its state layout | region guard (`ZT_ROC`) and error `E16085` on violation |
| Derivative GST | `ZstLeibnizPlan` and **adjoint plans** (10.1), summaries | `conditions_ok` certificate; the adjoint rules of 10.1 |
| Weights Update & Backpropagation Engine ([`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)) | adjoint plans of recurrent layers (EMA/momentum, state-space layers, IIR filtering layers), stability / time-constant attributes of class summaries | rule 3/4/6/10 of 10.1; real-input conventions stated |
| Symbolic algebra / simplifier | expression handle + convention + ROC + causality + stamp | stamp is never upgraded |
| `$std::signals`, `$std::advmath` solvers | filter plans (`ZstFilterPlan`: form, sections, ring, cost), stability verdicts, circle-sampling grids, exactness class, seed | `err_bound`, `err_is_rigorous`, ring |
| Documentation / query tooling | the technique trail (`--emit=zt-trace`) | deterministic order |

## 13.2 VIR `zt.*` group (PENDING CONVENTION)

`zt.eval_closed`, `zt.conv`, `zt.prop`, `zt.roc`, `zt.series`, `zt.pf_res`, `zt.recur`, `zt.biquad`, `zt.lattice`, `zt.stab`, `zt.map_s2z`, `zt.poly`, `zt.num_inv`, `zt.adjoint`, `zt.stamp`, `zt.exact`. These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*`, the IST's `integ.*` and the FST's `ft.*` groups; they map one-to-one onto the opcodes of 12.5.

---

# 14. PUBLIC API (`$std::tree::z::shadow`)

```vetra
at $env:$path::$default <- "std.tree.z_transform" get { "ZTransformTree", "ZTransformTreeBuilder", "ZEpochGuard",
                                                         "InvZTransformTree", "InvZEpochGuard", "ExprDag" }
# the emitters ZTransformEmitter / InvZEmitter named in the container flow diagrams are not exported by the containers (PENDING CONVENTION)

$struct: ZstConfig {
    $field: TecConfig tec;                  # shared TEC budgets and policies (Fourier engine 14): ladder_budget, peel_budget, n_points, tol_stamp, handoff, strict, convention_policy, allow_unverified
    $field: ZConvention convention;         # default A: bilateral z, sign -1, T = 1
    $field: u8  roc_policy;                 # ZstRocPolicy: Require (bilateral default), CausalDefault (unilateral default), StableDefault, Enumerate
    $field: u16 series_len;                 # default prefix length for recount / unspecified-length inverse (default 64)
    $field: f64 circle_eps;                 # circle-inversion error target (default 1e-12)
    $field: u8  exact_bits_max;             # largest word planned in i64 (default 62)
    $field: f64 tol_stab;                   # reflection-coefficient tolerance for float coefficients (default 1e-9)
    $field: u16 peel_poles_max;             # largest denominator degree handed to PF without a cost check (default 64)
    $field: u8  allow_numeric_fallback;     # circle / CZT / Pade realisation when the symbolic ladder fails
    $field: u32 max_region_nodes;           # safety cap, default 4_194_304
    $field: u32 inline_budget;              # callee inline threshold (VIR cost units)
    $field: u32 lanes_pow2;                 # 2^k matching lanes
    $field: u32 max_eval_text_bytes;        # $eval text cap
}

$cls: "TecConventionRegistry" {             # shared (Fourier engine 14); the Z engine registers ZConvention under the engine-kind tag
    $mtd:"convert"($self_ref, &ZstResult r, &ZConvention to) -> Result[ZstResult, ZstError];   # E16084 on a missing atom rule; bilateral->unilateral returns a re-plan
    $mtd:"close_up"($self_ref, &ZConvention c) -> bool;                                       # contour orientation (7.2)
}

$cls: "TecPairIndex" {                      # forward PHF + reverse index keyed by (X text, ROC class) (6.9)
    $mtd:"lookup_fwd"($self_ref, u32 key32, u8 shape) -> Option[RuleRef];
    $mtd:"lookup_rev"($self_ref, u32 key32, u8 roc_class, u8 shape) -> $list[RuleRef];       # a list: shared texts return every candidate
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "ZstRuleAutomaton" {                  # compiled RegexSet of transitions
    $static $method: "compile"(&ZTransformTree fwd, &InvZTransformTree inv, &RegexLimits limits) -> $handle[Result[$own ZstRuleAutomaton, ZstMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_shas"($self_ref) -> ($arr[u8], $arr[u8]);
}

$cls: "ZTransformShadowTree" {              # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[ZstNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"recurrences"($self_ref) -> $list[ZstRecurrence];
    $mtd:"region_of"($self_ref, u32 request_node) -> &ZRegion;
    $mtd:"summary"($self_ref) -> &FunctionZstSummary;
}

$cls: "ZstBuilder" {
    $static $method: "new"(&ZTransformTree fwd, &InvZTransformTree inv, &ZstRuleAutomaton automaton, ZstConfig cfg) -> ZstBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[ZTransformShadowTree, ZstError]];          # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[ZTransformShadowTree, ZstError]];                # regex lexer path
}

$cls: "ZstRocAlgebra" {                     # 7.7: pure, total functions on ZRoc
    $static $method: "intersect"(&ZRoc a, &ZRoc b) -> ZRoc;
    $static $method: "scale"(&ZRoc a, f64 abs_base) -> ZRoc;                                  # a**n * x[n]
    $static $method: "invert"(&ZRoc a) -> ZRoc;                                               # x[-n]
    $static $method: "shift_hull"(&ZRoc a, i64 k) -> ZRoc;                                   # delay/advance: recompute z = 0 / z = inf
    $static $method: "resample"(&ZRoc a, i8 kind, u32 factor) -> ZRoc;                       # up: r**(1/L), down: r**M
    $static $method: "candidates"(&ZRat r) -> $list[ZRoc];                                    # the k + 1 annuli of a rational X
    $static $method: "classify"(&ZRoc a) -> u8;                                               # ZstCausal
}

$cls: "ZstStability" {                      # 7.10: exact on Q / QParam
    $static $method: "schur_cohn"(&ZRat r) -> (u8 stab, $list[f64] reflection);
    $static $method: "jury"(&ZRat r) -> (u8 stab, u32 guard_nodes);                           # symbolic coefficients yield parameter inequalities
}

$cls: "ZstPlanner" {
    $static $method: "new"(&ZTransformTree fwd, &InvZTransformTree inv, &ZstPeers peers) -> ZstPlanner;
    $async $mtd:"plan"($self_ref, &ZTransformShadowTree zst, u32 request_node, ZstWish wish, f64 tol, u64 tc) -> $handle[Result[ZstPlan, ZstError]];   # stages D-E
}

$struct: ZstPeers {                         # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle partial_fractions; $field: $handle limits; $field: $handle series; $field: $handle sequences;
    $field: $handle integral; $field: $handle residue; $field: $handle func_approx;
    $field: $handle fourier; $field: $handle laplace; $field: $handle mellin; $field: $handle hankel;
}

$cls: "ZstEmitter" {
    $static $method: "new"() -> ZstEmitter;
    $async $mtd:"emit_vir"($self_ref, &ZstPlan plan, u64 tc) -> $handle[Result[$buf[u8], ZstError]];                         # zt.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &ZstPlan plan, u64 tc) -> $handle[Result[$buf[u8], ZstError]];                    # Tier-1 ZT_* ops (0x0100..0x010F)
    $async $mtd:"emit_kernels"($self_ref, &ZstPlan plan, u64 tc) -> $handle[Result[$arr[u32], ZstError]];                    # Tier-2/3 recurrence / biquad / lattice kernel ids
    $async $mtd:"emit_adjoint"($self_ref, &ZstPlan plan, u64 tc) -> $handle[Result[ZstPlan, ZstError]];                      # adjoint plan of 10.1
}

$cls: "ZstAsyncService" {                   # query-cached async front
    $static $method: "start"(&ZTransformTree fwd, &InvZTransformTree inv, ZstPeers peers, ZstConfig cfg) -> ZstAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionZstSummary, ZstError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, ZstWish wish, f64 tol, u64 tc) -> $handle[Result[ZstPlan, ZstError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, ZstWish wish, f64 tol, u64 tc) -> $handle[Result[ZstPlan, ZstError]];     # $eval path, canonical-hash cached
    $async $mtd:"transform"($self_ref, TransformRequest req, u64 tc) -> $handle[Result[TransformReply, ZstError]];              # IST/sibling-facing: kinds 6 and 7
    $async $mtd:"leibniz_plan"($self_ref, u32 request_node, u32 wrt, u64 tc) -> $handle[Result[ZstLeibnizPlan, ZstError]];       # called by the derivative GST
    $async $mtd:"adjoint_plan"($self_ref, u64 plan_hash, u8 mode, u64 tc) -> $handle[Result[ZstPlan, ZstError]];                  # called by the derivative GST
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                    # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> ZstPlanGuard;                                                                        # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> ZstStats;
}

$cls: "ZstPlanGuard" {                      # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &ZstPlan;
}

$struct: ZstLeibnizPlan { u32 inner_request; u8 conditions_ok; u8 certificate; }
$struct: ZstStats { u64 functions; u64 requests; u64 phf_hits; u64 rev_hits; u64 regex_candidates; u64 regex_verified; u64 conversions; u64 handoffs;
                    u64 handoff_timeouts; u64 closed_forms; u64 recurrences; u64 stability_exact; u64 roc_ambiguous; u64 numeric_plans; u64 stamp_failures; u64 plan_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `zst_request_lifecycle_fsm`

```vetra
$struct: $state_zst_unseen        { $id: 0; u64 def_id; }
$struct: $state_zst_classifying   { $id: 1; u32 visited; u32 total; }
$struct: $state_zst_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_zst_region        { $id: 3; u32 requests; u32 recurrences; }
$struct: $state_zst_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_zst_converting    { $id: 5; u32 leaf; u8 from_label; u8 to_label; }
$struct: $state_zst_awaiting      { $id: 6; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_zst_verifying     { $id: 7; u32 result_id; u8 stamp_kind; }
$struct: $state_zst_planned       { $id: 8; u32 n_results; u64 cost_estimate; }
$struct: $state_zst_emitted       { $id: 9; u64 plan_hash; }
$struct: $state_zst_stale         { $id: 10; u64 old_plan_hash; u32 pins; }
$struct: $state_zst_failed        { $id: 11; str error_code; u32 node; }

$stmac: ($name <- "zst_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_zst_unseen;

    $transition: ($from <- &$state_zst_unseen,      $to <- &$state_zst_classifying, $guard <- (build_requested == true))        { $current_state <- &$state_zst_classifying; }
    $transition: ($from <- &$state_zst_classifying, $to <- &$state_zst_matching,    $guard <- (all_nodes_classified == true))   { $current_state <- &$state_zst_matching; }
    $transition: ($from <- &$state_zst_matching,    $to <- &$state_zst_matching,    $guard <- (next_level_ready == true))       { $current_state <- &$state_zst_matching; }
    $transition: ($from <- &$state_zst_matching,    $to <- &$state_zst_region,      $guard <- (all_levels_matched == true))     { $current_state <- &$state_zst_region; }
    $transition: ($from <- &$state_zst_region,      $to <- &$state_zst_planning,    $guard <- (region_done == true))            { $current_state <- &$state_zst_planning; }
    $transition: ($from <- &$state_zst_planning,    $to <- &$state_zst_planning,    $guard <- (rung_reduced == true))           { $current_state <- &$state_zst_planning; }
    $transition: ($from <- &$state_zst_planning,    $to <- &$state_zst_converting,  $guard <- (convention_mismatch == true))    { $current_state <- &$state_zst_converting; }
    $transition: ($from <- &$state_zst_converting,  $to <- &$state_zst_planning,    $guard <- (conversion_done == true))        { $current_state <- &$state_zst_planning; }
    $transition: ($from <- &$state_zst_planning,    $to <- &$state_zst_awaiting,    $guard <- (handoff_issued == true))         { $current_state <- &$state_zst_awaiting; }
    $transition: ($from <- &$state_zst_awaiting,    $to <- &$state_zst_planning,    $guard <- (reply_or_deadline == true))      { $current_state <- &$state_zst_planning; }
    $transition: ($from <- &$state_zst_planning,    $to <- &$state_zst_verifying,   $guard <- (candidate_result == true))       { $current_state <- &$state_zst_verifying; }
    $transition: ($from <- &$state_zst_verifying,   $to <- &$state_zst_planning,    $guard <- (stamp_failed == true))           { $current_state <- &$state_zst_planning; }
    $transition: ($from <- &$state_zst_verifying,   $to <- &$state_zst_planned,     $guard <- (all_results_stamped == true))    { $current_state <- &$state_zst_planned; }
    $transition: ($from <- &$state_zst_planning,    $to <- &$state_zst_failed,      $guard <- (ladder_exhausted == true))       { $current_state <- &$state_zst_failed; }
    $transition: ($from <- &$state_zst_planned,     $to <- &$state_zst_emitted,     $guard <- (code_published == true))         { $current_state <- &$state_zst_emitted; }
    $transition: ($from <- &$state_zst_emitted,     $to <- &$state_zst_stale,       $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_zst_stale; }
    $transition: ($from <- &$state_zst_stale,       $to <- &$state_zst_classifying, $guard <- (rebuild_requested == true))      { $current_state <- &$state_zst_classifying; }
}
```

---

# 16. ERRORS

Reused: container errors of [`z-tree-container.md`](./z-tree-container.md) section 13 (`ZRuleNotFound` E8181, `ZROCViolation` E8182, `ZCatalogCorruptError` E8188) and [`inv-z-tree-container.md`](../inv-z-transform/inv-z-tree-container.md) section 13 (`InvZRuleNotFound` E8189, `InvZROCMissing` E8190, `InvZCatalogCorruptError` E8196) are *tree-lookup* errors and are carried unchanged inside `ZstError` details; regex `E9290..E9299` (carried inside `ZstMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails; the IST's `E16001..E16008`, the residue engine's `E16021..E16028`, the Fourier engine's `E16061..E16068`, the Laplace engine's `E16071..E16078` and the other peers' blocks when a peer reply fails. The ZST's own errors use the assigned block **`E16081..E16088`**; no code of the block is left unused (all eight are defined); `E16089..E16090` are **left unused** for later ZST extensions (`E16091` and above belong to the Mellin engine).

> **PENDING CONVENTION**: `ZstError` -> `E16081..E16088` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16081..E16088")
$enum: ZstError : u16 {
    ZstNoMethod,            # E16081: ladder exhausted with no closed form and numeric fallback disabled; Opaque sequence without @zt_rule; ill-posed inverse without a regulariser
    ZstUndefined,           # E16082: the transform does not exist (empty ROC: faster-than-exponential growth, two-sided sequence with no common annulus, `a**abs(n)` with abs(a) >= 1), a sum/convolution with disjoint ROCs, a theorem hypothesis fails (final value with a pole on the circle, initial value on a non-causal sequence, Parseval with unit circle outside the ROC)
    ZstVerifyFailed,        # E16083: every candidate result failed its stamp (series recount / round trip / Parseval / summation mismatch, sidedness-annulus mismatch)
    ZstConventionError,     # E16084: unknown or unlabelled convention, an atom with no conversion rule, conflicting conventions of one theorem, unilateral shift with no declared initial state
    ZstDomainViolation,     # E16085: evaluation outside the ROC, ambiguous ROC (rational X with k + 1 candidates under policy Require, or a pole on the circle under StableDefault), DTFT requested with the unit circle outside the ROC, exact-ring bit bound exceeded under strict, required guard not established in strict mode
    ZstTextError,           # E16086: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail), or an unparsable ROC clause
    ZstBudgetExceeded,      # E16087: ladder budget, wall-time budget, denominator-degree / series-length / circle-size cap, build-queue backpressure or region-size cap exceeded
    ZstHandoffFailed        # E16088: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: ZstErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; u32 roc_alternatives; }      # rung = ZstTechnique where the failure occurred (255 = n/a); roc_alternatives lists the candidate annuli of an E16085
$struct: ZstMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }          # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| `ztrans(2**n*u[n] + 0.5**n*u[-n-1])` (ROCs `abs(z) > 2` and `abs(z) < 0.5`, no common annulus) | `E16082` (7.6) |
| `ztrans(a**abs(n))` with `abs(a) >= 1`, `ztrans(factorial(n))`, `ztrans(1)` two-sided | `E16082` (`empty = 1`) |
| `iztrans(1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))))` with no ROC, policy `Require` | `E16085` listing the three annuli; policy `Enumerate` returns three results (7.7) |
| `iztrans(z/(z - 1))` under `StableDefault` (pole on `abs(z) = 1`) | `E16085` (no annulus contains the circle) |
| evaluate `X(1)` for the causal `2**n*u[n]` (`1` outside `abs(z) > 2`) | `E16085` |
| final value theorem on `(-1)**n*u[n]` | `E16082` with a `ProvenNone` stamp (7.8) |
| initial value theorem on `u[n + 2]`-type (`z = inf` not in the ROC) | `E16082` |
| series recount, round trip, Parseval or sampled-sum mismatch beyond `tol_stamp` | `E16083`; candidate discarded, ladder continues first |
| mixed label-A and label-D operands with a missing atom rule; `Z_+{x[n - 1]}` with no declared `x[-1]` | `E16084` |
| `$eval` text too long / un-lexable / bad ROC clause | `E16086` |
| 256 rung applications used without a verified result | `E16087` (numeric fallback still available) |
| mandatory residue / partial-fraction / sequences call timed out | `E16088` |

---
# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { ZstDir, ZstSide, ZstReqKind, ZstNodeKind, ZstMatchSource, ZstTechnique, ZstCausal, ZstStab, ZstExact, ZstRing, ZstWish,
               ZstRocPolicy, ZstForm, ZstMap, ZstFlag, ZstError },
    $struct: { ZstNodeHot, ZstNodeCold, ZConvention, ZRoc, ZRegion, ZRat, ZstRecurrence, ZstResult, ZstStep, ZstFilterPlan, ZstPlan,
               FunctionZstSummary, ZstConfig, ZstStats, ZstLeibnizPlan, ZstRecurrenceRequest, ZstGridRequest, ZstRegularRequest, ZstErrorDetail, ZstMatchError, ZstPeers,
               $state_zst_unseen, $state_zst_classifying, $state_zst_matching, $state_zst_region, $state_zst_planning, $state_zst_converting,
               $state_zst_awaiting, $state_zst_verifying, $state_zst_planned, $state_zst_emitted, $state_zst_stale, $state_zst_failed },
    $obj:    { ZstRuleAutomaton, ZTransformShadowTree, ZstBuilder, ZstRocAlgebra, ZstStability, ZstPlanner, ZstEmitter, ZstAsyncService, ZstPlanGuard },
    $stmac:  { zst_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python 3** (direct series sums with truncation `N = 400..4000`, exact `Fraction` and big-integer arithmetic, midpoint-rule integrals over the unit circle, direct DFTs on circles, central differences); the stated closed forms agree with them to the digits shown. Node ids are illustrative.

## 17.1 Example A — a class with a `$param` field: transfer function, ROC, stability, theorems, parameter derivative

```vetra
$cls: "LeakyIntegrator" {
    $field: $param[float64] a;                                                         # pole, abs(a) < 1 assumed by the guard
    $mtd:"response"($self_ref, c64 z) -> c64 { $ret ztrans(self.a**n * u[n], n, z); }                    # = 1/(1 - a/z), abs(z) > abs(a)
    $mtd:"dc_gain"($self_ref) -> f64 { $ret ztrans(self.a**n * u[n], n, z).at(1); }                      # H(1), needs z = 1 in the ROC
    $mtd:"energy"($self_ref) -> f64 { $ret sum(self.a**(2*n), n, 0, $inf); }                              # Parseval route
    $mtd:"d_response"($self_ref, c64 z) -> c64 { $ret diff(ztrans(self.a**n * u[n], n, z), self.a); }
}
```

| id | request / flat line | class | technique / rule | `src` | stamp |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `pow/2 Ca N` -> `E`; `call:u/1 N` -> `S`; `mul/2 E S` | `Kgeo_causal` | catalog row `a**n*u[n] -> 1/(1 - a*z**(-1)), abs(z) > abs(a)` (P01.C02), label A | `PhfExact` | `Tabulated` |
| 2 | request `response`: `Ztrans`, forward, bilateral | — | region: `r_in = abs(a)`, `r_out = inf`, hull `[0, inf)`, causal, `incl_inf = 1`, `incl_zero = 0`; guard `abs(a) < 1` (type-discharged for constants) makes `unit_circle = 0`; stability `Stable` (Jury on `D(z) = z - a`: `abs(a) < 1`) | — | `Symmetry` |
| 3 | request `dc_gain` | — | `z = 1` lies in the ROC iff `abs(a) < 1`: guard `ZT_ROC`; `H(1) = 1/(1 - a)` | `Structural` | `Quadrature` |
| 4 | request `energy` | — | unit circle in ROC, `x in l2`: Parseval (7.8): `1/(1 - a**2)` | `Structural` | `Parseval` |
| 5 | request `d_response` | — | derivative GST differentiates the result expression in `a`; certificate `1` (10.1) | `Handoff` | `Quadrature` |

For `a = 0.8`, `z = 1.2*e**(0.7i)`: `response = 1.1541259810 - 1.0113588639i` (direct series `sum 0.8**n*z**(-n)` agrees to `1e-15`). `dc_gain =` **5.0** (`1/(1 - 0.8)`); the step response `s[n] = 5*(1 - 0.8**(n+1))` has `s[60] = 4.99999387`, so the final value theorem (7.8: the pole of `(1 - z**(-1))*H` is `0.8`, inside the circle) gives `5`; the initial value `lim_(z->inf) X = 1 = x[0]`. `energy =` **2.7777778**: the sum and the unit-circle integral `(1/(2*pi)) integral abs(1/(1 - 0.8*e**(-i*w)))**2 dw` (midpoint rule, `20000` panels) are both `2.7777777778`. `d_response =` **`-1.0562074407 - 1.6538902723i`** (closed form `z**(-1)/(1 - a/z)**2`, central difference `-1.0562074408 - 1.6538902723i`, series `sum n*a**(n-1)*z**(-n)` equal; difference `1.4e-10`). Result: convention `A`, type `Function`, space `Sequence`, exactness `Symbolic` (a closed form in `a`), annulus `abs(z) > abs(a)`; the class summary marks all four methods symbolic in `a` and exports the invariant `abs(a) < 1`.

## 17.2 Example B — composite recognition: a delayed, damped cosine

`ztrans((1/3)**(n - 2) * cos(pi*(n - 2)/4) * u[n - 2], n, z)`.

| id | flat line | class | note |
| :-: | :--- | :--- | :--- |
| 1 | `sub/2 N C2` -> `A` | `A` | shift by `k = 2` (integer constant) |
| 2 | `pow/2 C1_3 A` -> `E`; `call:cos/1 mul(C, A)` -> `T`; `call:u/1 A` -> `S` | `E`, `T`, `S` | geometric, trig and step factors **of the same argument `A`** |
| 3 | `mul/3 E T S` | `Fdamp` | **damped-cosine fusion**, verified: `r = 1/3` constant, `w0 = pi/4` constant, one shared affine argument |

Trail: `[Table: pass (composite), Linearity: pass (one term), Shift: applied (rule 3, hull [0, inf) -> [2, inf)), Table: hit r**n*cos(w0*n)*u[n] with r = 1/3, w0 = pi/4]`. Derivation: `X(z) = z**(-2) * (1 - r*cos(w0)*z**(-1))/(1 - 2*r*cos(w0)*z**(-1) + r**2*z**(-2))`, ROC `abs(z) > 1/3` with **`z = 0` excluded** (the delay by 2 puts a double pole at the origin; hull `n_hi = inf`, `n_lo = 2`, `incl_inf = 1`). At `z = 0.9*e**(0.5i)` the closed form is **`0.7541447328 - 1.3323522869i`** and the direct sum `sum_(n>=2) (1/3)**(n-2)*cos(pi*(n-2)/4)*z**(-n)` (3000 terms) gives `0.7541447328 - 1.3323522869i` (agreement `2e-16`). Convention `A`, causal, stable (`unit_circle = 0`: `1/3 < 1`), stamp `RoundTrip` (the first 16 samples regenerated by long division of the closed form) plus `Symmetry`. Two wrapper applications and one table probe replace a general-purpose summation.

## 17.3 Example C — equality marker, failing marker, and "same `X(z)`, different sequence"

**Equality marker.** `ztrans(conv(a**n*u[n], a**n*u[n]), n, z)`, flat lines `mul/2 E S` -> `Fgeo`, `call:conv/2 Fgeo =`; the pattern `^call:conv/2 Fgeo =$` (no back-reference) selects the square rule: `X(z)**2 = 1/(1 - a*z**(-1))**2` with ROC `abs(z) > abs(a)` and, as a pair row, `(n + 1)*a**n*u[n]` (verify confirms hash-cons equality). At `a = 0.6`, `z = 1.1*e**(0.3i)`: `3.1193419404 - 2.3681281576i` from `sum (n + 1)*a**n*z**(-n)` and from `1/(1 - a/z)**2` (agreement `4e-16`).

**Failing marker.** `conv(0.5**n*u[n], 0.25**n*u[n])`: `conv/2 Fgeo Fgeo2`, the bases differ so the marker is **false**; rung 7 (`ProductConv`) gives `X*Y = 1/((1 - 0.5*z**(-1))*(1 - 0.25*z**(-1)))`, ROC the intersection `abs(z) > 0.5`, and the inversion rung 13 returns `(0.5**(n+1) - 0.25**(n+1))/(0.5 - 0.25)*u[n]`; at `n = 5` the direct convolution sum is **0.0615234375** and the closed form `(0.015625 - 0.000244140625)/0.25 = 0.0615234375` (exact in `Fraction`).

**Same `X(z)`, different sequence (policy `Enumerate`).** `iztrans(1/((1 - 0.5*z**(-1))*(1 - 2*z**(-1))), z, n)` has poles `0.5` and `2`: **three** annuli (7.7), `A_1 = -1/3`, `A_2 = 4/3`:

| ROC | sequence | direct sum at the test point | closed form |
| :--- | :--- | :-: | :-: |
| `abs(z) > 2` (causal, unstable) | `(-1/3)*0.5**n + (4/3)*2**n`, `n >= 0` | `z = 3`: `3.6` | `3.6` |
| `0.5 < abs(z) < 2` (two-sided, **contains the unit circle**) | `(-1/3)*0.5**n*u[n] - (4/3)*2**n*u[-n - 1]` | `z = 1`: `-2.0` | `-2.0` |
| `abs(z) < 0.5` (anti-causal) | `(1/3)*0.5**n*u[-n - 1] - (4/3)*2**n*u[-n - 1]` | `z = 0.25`: `0.1428571` | `0.1428571` |

The three results have different causality, hull and stability (`Unstable`, `Stable`, `Unstable` for an anti-causal system with a pole inside the circle) and **pass the uniqueness check** of 8.4 (distinct sequences).

**ROC propagation through a chain.** `x[n] = 0.5**abs(n)` (`Kgeo_two`, ROC `0.5 < abs(z) < 2`), then `2**n * x[n]`: scaling gives `(1, 4)` with the unit circle on the boundary (`unit_circle = 2`); at `z = 2*e**(0.3i)` the two-sided sum and `X(z/2)` both equal `2.5452761279`. Then `y[n] = x[-n]` of the causal `0.5**n*u[n]`: `1/(1 - 0.5*z)`, ROC `abs(z) < 2`, `incl_zero = 1` (hull `(-inf, 0]`); at `z = 1.5` the sum is `4.0` (closed `4.0`). A **sum without a common annulus** (`2**n*u[n] + 0.5**n*u[-n - 1]`) is `E16082`, with the two ROCs reported in the detail.

## 17.4 Example D — `$eval` text: forward, inverse, two inversion routes, circle inversion, unilateral initial conditions

```vetra
$async $fn:"repl_z"(&ZstAsyncService svc, u64 tc) -> Result[ZstPlan, ZstError] {
    $var: $handle[Result[ZstPlan, ZstError]] h <- svc.eval_plan("ztrans(0.5**n*cos(pi*n/3), n, z)", ZstWish::Both, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> plan -> verify, cached by canonical token hash
}
```

Tokens: `ztrans IDENT`, `( OP`, `0.5 NUMBER`, `** OP`, `n IDENT`, `* OP`, `cos IDENT`, `( OP`, `pi IDENT`, `* OP`, `n IDENT`, `/ OP`, `3 NUMBER`, `) OP`, `, OP`, `n IDENT`, `, OP`, `z IDENT`, `) OP`. The Pratt parser yields a bilateral `Ztrans` request on `mul(pow(0.5, n), cos(pi*n/3))`: **no `u[n]` factor**, so the sequence is **two-sided**: the sum over `n < 0` diverges (`0.5**n` grows) and the plan is `E16082` for the bilateral request; the intended causal request carries `u[n]` or label B. With the unilateral convention (`Z_+`), the flat lines `pow/2 C1_2 N` -> `E`, `call:cos/1 mul(C, N)` -> `T`, `mul/2 E T` hit the table row `r**n*cos(w0*n)*u[n]` with `r = 0.5`, `w0 = pi/3`: `X_+(z) = (1 - 0.25*z**(-1))/(1 - 0.5*z**(-1) + 0.25*z**(-2))`, ROC `abs(z) > 0.5`; at `z = 1.5` both the series `sum_(n>=0) 0.5**n*cos(pi*n/3)*z**(-n)` and the closed form give **`1.0714285714`**. The text states no side, so label A applies (7.2) and the plan is `E16082` with the diagnostic note *no `u[n]` factor and no unilateral annotation: did you mean `Z_+`?*; a text with the annotation `Z_+{...}` or a `u[n]` factor proceeds as below (in `strict` mode an unannotated sequence that is only causal by an assumption is `E16084`).

**Inverse, text `iztrans(z/((z - 1/2)*(z - 1/3)), z, n)` with `abs(z) > 1/2`.** The native inverse PHF has no key for the literal; the matcher classifies `Rz` with poles `{1/2, 1/3}` (one candidate annulus per policy, here stated), delay extraction gives `X = z**(-1)*Y` with `Y = 1/((1 - z**(-1)/2)*(1 - z**(-1)/3))`. **Route 1** (rung 13, `z`-form, division by `z` mandatory): `X(z)/z = 6/(z - 1/2) - 6/(z - 1/3)`, hence `X = 6*z/(z - 1/2) - 6*z/(z - 1/3)` and `x[n] = 6*(0.5**n - (1/3)**n)*u[n]`. **Independent second route** (the stamp must not reuse the first): residues of `X(z)*z**(n-1) = z**n/((z - 1/2)*(z - 1/3))` give `6*0.5**n` and `-6*(1/3)**n`: equal. **Series route** (rung 15): `a_1 = -5/6`, `a_2 = 1/6`, `b_1 = 1`: `x = 0, 1, 5/6, 19/36, ...` with `x[3] = 0.5277778 = 6*(0.125 - 1/27)`. First nonzero sample `x[1] = b_M/a_N = 1` (`deg den - deg num = 1`). **Circle inversion** (rung 19, `r = 0.8`, `M = 32`, `n = 3`): `0.5277779982` against `0.5277777778`, error `2.2041e-7`, which is **exactly** the aliasing term `sum_(m>=1) x[3 + 32*m]*0.8**(-32*m) = 2.2041e-7`; the plan therefore reports `err_bound = C*R**n*(R/r)**M/(1 - (R/r)**M)` with the proved growth `abs(x[l]) <= 6*(1/2)**l` (`C = 6`, `R = 1/2`, limits hand-off): `2.2041e-7` (equal to the observed error up to `1e-12`), `err_is_rigorous = 1`. Stamp `RoundTrip` (forward transform of the result reproduces `X` with the annulus), stability `Stable`.

**Unilateral initial conditions.** `iztrans` of the solution `Y_+` of `y[n] - 0.9*y[n-1] + 0.2*y[n-2] = u[n]`, `y[-1] = 1.5`, `y[-2] = -0.7`: see 17.6.

## 17.5 Example E — filter design: bilinear Butterworth, stability, structure, lattice, quantisation

```vetra
$cls: "ButterLP2" {
    $field: $param[float64] wc;                                                        # digital cutoff in rad/sample
    $mtd:"design"($self_ref) -> ZstFilterPlan { $ret bilinear(butter_analog(2), self.wc); }   # request kind Design
    $mtd:"stable"($self_ref) -> bool { $ret is_stable(self.design()); }
}
```

`wc = 0.2*pi`: rung 11 (`Sampling`), map `BilinearPrewarp`, analog prototype `H_c(s) = W_c**2/(s**2 + sqrt(2)*W_c*s + W_c**2)` from the Laplace engine, `K = tan(w_c/2) = 0.3249197`, `D_0 = 1 + sqrt(2)*K + K**2 = 1.5650786`: **`b = (0.0674553, 0.1349105, 0.0674553)`, `a = (1, -1.1429805, 0.4128016)`**; `H(1) = 1.0000000`, `abs(H(e**(i*w_c)))**2 = 0.5` (half-power exact to `6e-16`). **Stability**: Jury `D(1) = 0.2698211 > 0`, `D(-1) = 2.5557821 > 0`, `abs(a_2) = 0.4128 < 1`; Schur-Cohn `k = (-0.8090170, 0.4128016)`; poles `0.5714903 +- 0.2935992i`, modulus `0.6424964`; `unit_circle = 0`, `ZstStab = Stable`. **Pole map**: analog poles `W_c*e**(+-3*i*pi/4)` with `W_c = (2/T)*tan(w_c/2) = 649.839` (`T = 1 ms`) map by `z = (1 + p*T/2)/(1 - p*T/2)` to the same poles. **Warping statement carried in the plan**: the digital 100 Hz point corresponds to analog `103.425 Hz`; an unwarped analog design at `100 Hz` lands at `96.892 Hz`. **Structure** (7.11): order 2 gives one section; `Direct2T`, 5 multiplications, 4 additions, 2 delays; for the clustered order-6 filter of 7.11 the sensitivity `S = 7.4e4 > S_cascade` selects `Cascade`: at 10-bit coefficients the direct form has a pole of modulus `1.2702` (unstable), the cascade `0.9798` (stable). **Lattice**: `k_1 = -0.8090170`, `k_2 = 0.4128016` rebuild `a_1 = k_1*(1 + k_2) = -1.1429805`, `a_2 = k_2` (exact consistency check of the all-pole lattice). **Impulse-invariance variant** of the same analog family (first-order `1/(s + 100)`, `T = 1 ms`): `H(z) = T/(1 - e**(-0.1)*z**(-1))`, pole `0.9048374`, DC gain `0.0105083` versus `0.01` analog (5.1 % aliasing error) and the Poisson link with the `-1/2` jump term (7.11, `1.0083695 - 2.9749751i` at `s = 300i`). **Low-pass to high-pass**: `alpha = -0.6180340` for prototype `0.2*pi` to cutoff `0.4*pi`. The `ZstFilterPlan.ring` is `Float64` (the coefficients involve `tan`); the stability verdict is taken on the **rounded** coefficients.

## 17.6 Example F — a recurrence in code, solved with initial conditions; exact integers

```vetra
$fn:"run"(u32 N) -> $seq[f64] {
    $var: $seq[f64] y;  y[-1] <- 1.5;  y[-2] <- -0.7;
    $for n in 0..N { y[n] <- 1.0 + 0.9*y[n-1] - 0.2*y[n-2]; }                    # forcing u[n] = 1, unilateral initial conditions
    $ret y;
}
```

Stage A emits a `Recurrent` node for `y` (`ZstRecurrence`: `order_a = 2`, `a = (-0.9, 0.2)`, `b = (1)`, `init = (1.5, -0.7)`, `forcing = u[n]`, LTI, constant coefficients). The race (9.2, 12.1) runs the **Z route** (transfer function `H = 1/((1 - 0.4*z**(-1))*(1 - 0.5*z**(-1)))`, `Y_+` by 7.9, PF, ROC `abs(z) > 0.5`, causal, `Stable`: `D(1) = 0.3`, `D(-1) = 2.1`, `abs(a_2) = 0.2`) and the **sequences route**; both give, and the exact rational check confirms **for `n = 0..11`** (`Fraction` arithmetic): **`y[n] = 10/3 - (22/75)*0.4**n - (11/20)*0.5**n`**, with `y[0] = 2.49`, `y[1] = 2.941`, `y[2] = 3.1489`; the initial-condition terms of `Y_+` produce the `0.4**n` and `0.5**n` coefficients (the formula of 7.9 at `z = 2` equals the simulated sum `5.566666667`), the forced response is the constant `10/3 = H(1)` (final value `3.3333333`; `y[11] = 3.3330525`). Natural response = poles of `H` (`0.4`, `0.5`), forced = pole of `X` (`1`). The plan compiles the loop to `ZT_RECUR` (`Direct2T`, state of 2 words, no history buffer, exact in `Q` if the literals are rationals).

**Exact integers.** `fib(n)` defined by `f[n] <- f[n-1] + f[n-2]` with `f[0] = 0`, `f[1] = 1`: transform `z/(z**2 - z - 1)` (row of P01.C02), poles `(1 +- sqrt(5))/2`, ROC `abs(z) > 1.618`, **unstable** (`rho = 1.618`; Schur-Cohn exact: `k_2 = -1`, `abs(k_2) = 1` stops the recursion as a marginal candidate, the reciprocal-factor test of 7.10 finds no unit-circle factor, so the verdict is `Unstable`). Ring `Z`, `ExactRing`: `i64` safe up to `F_92 = 7540113804746346429` (`F_93 = 12200160415121876738 > 2**63 - 1`), `i128` up to `F_184`; `F_90 = 2880067194370816120` (62 bits). A float plan would be labelled `Float`: the double recursion gives `2880067194370816000` (error `120`; first inexact step at `n = 82`) and the Binet form `2880067194370824704` (error `-8584`). Long division of `1/(1 - z**(-1) - z**(-2))` gives `1, 1, 2, 3, 5, 8, 13, 21, 34, 55` exactly (the stamp for the closed form).

## 17.7 Example G — multirate: down-sampling, polyphase, noble identity, ROC

`ztrans(x[2*n], n, z)` for a finite sequence `x` (12 random integers, seed 7): rung 8 (`Multirate`) rewrites to `(1/2)*(X(z**(1/2)) + X(-z**(1/2)))`; at `z = 0.9*e**(0.4i)` the transform of the decimated sequence is **`1.7376682 + 7.8594011i`** from `y[n] = x[2n]` and from the formula. Polyphase: `X(z) = X_0(z**2) + z**(-1)*X_1(z**2)` gives `4.2102779 + 9.5991770i` both ways. Noble identity: `(down 2)( h-upsampled * x )` with `h = (1, -2, 3, 1)` equals `h * (down 2)(x)`; both give `0, 1, -7, 16, -20, -1, 13, -15` (exact integers); the planner moves the down-sampler first and the decimating FIR then costs `L = 4` multiplications per **output** sample instead of `L*M = 8` (7.14). ROC: `x[n] = 0.7**n*u[n]`, `M = 2`: `1/(1 - 0.49*z**(-1))`, ROC `abs(z) > 0.49 = 0.7**2`; at `z = 1.3` the sum is `1.6049383` (closed `1.6049383`). Roots-of-unity filter `M = 3`: `-70.41948 - 94.59417i` both sides.

## 17.8 Example H — adjoint rules and an optimiser class

**Adjoint of a recursive filter layer** `y = lfilter(b, a, x)`, `b = (0.3, 0.2, 0.1)`, `a = (1, -0.5, 0.2)`, `N = 16`: the plan emits `x_bar = reverse(lfilter(b, a, reverse(y_bar)))` (anti-causal recursion, same coefficients, stable because the poles `0.25 +- 0.3708i` of `z**2 - 0.5*z + 0.2` have modulus `sqrt(0.2) = 0.4472`) and the coefficient gradients `a_bar_k = -sum g[n]*y[n-k]`, `b_bar_k = sum g[n]*x[n-k]` with `g` the adjoint-filtered cotangent. *Checked*: `<T x, y_bar> = 0.2909053019 = <x, T^T y_bar>`; `dy/da_1` by central difference equals `-(1/A)(z**(-1) Y)` to `7.6e-11`; the finite Z transform at 7 points `0.9*e**(2*pi*i*k/7)`: `<A x, y> = <x, A^H y> = -5.175960689 - 17.728008652i`; up/down-sampler adjoint pair `-0.99133197 = -0.99133197`.

**An optimiser class.** `$cls: "EmaState" { $field: $param[float64] beta; $mtd:"update"(...) { m <- beta*m + (1 - beta)*g; } }`: the loop is a first-order IIR (`ZstRecurrence` `order_a = 1`, `b = (1 - beta)`), `H(z) = (1 - beta)/(1 - beta*z**(-1))`, causal, `Stable` for `abs(beta) < 1` (class invariant), DC gain `1`, time constant `-1/ln(beta) = 9.4912` samples for `beta = 0.9`, step response `1 - beta**(n+1)` (`y[9] = 0.6513`). The class summary exports these to the backpropagation engine; the adjoint of `update` over a horizon is the backward EMA (rule 3) and the vanishing-gradient statement `dm[n]/dm[n-k] = beta**k` is the unit-circle test of 7.17.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A classify (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16087` (region cap) |
| Stage B match | `O(region)` PHF probes (forward, native inverse, reverse) + `O(F)` regex lines (`F` = fusion-trigger nodes), levelised | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16081`, `ZstMatchError` |
| Stage C region | `O(region)` annulus algebra + `O(s)` peer limit queries | region arrays | per request | `E16082`, `E16085` |
| Stage D plan | `O(ladder_budget)` rung applications, each `O(candidate size)`; property chain `O(wrapper depth)` | memo DAG | tasks per request, speculative races | `E16081`, `E16087`, `E16088` |
| Convention conversion | `O(result size)` symbolic substitution | none | memoised, pure | `E16084` |
| Exact stability (Schur-Cohn / Jury) | `O(N**2)` rational operations | `O(N)` | single-flight per key | — |
| Partial fractions / residues | `O(N**2)` exact (PF), `O(m)` per pole (residue) | peer | peer tasks | `E16088` |
| Series recursion (first `L` samples) | `O(L*N)` | `O(N)` state | per request | `E16087` (length cap) |
| Circle inversion | `O(M log M)` (Fourier engine plan) | `O(M)` | batch / independent | — |
| Recurrence kernel execution | `O(1)` per sample, `O(max(M, N))` state | state buffer | independent channels | `E16085` (guard) |
| Stage E verify | `O(n_points)` evaluations, or one opposite-direction plan, or `O(L*N)` recount | stamp record | per result | `E16083` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16086` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `ztrans` / `inverse_z_transform` | Mathematica `ZTransform` / `InverseZTransform` | MATLAB `ztrans` / `iztrans`, Signal Processing Toolbox | SciPy `signal` | **Vetra ZST** |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Region of convergence | not returned | not returned for the general call | not returned (`residuez`, `tf2zpk` take the causal choice) | n/a | **annulus + hull + causality on every result; inversion requires one (7.7)** |
| Bilateral / unilateral | unilateral | unilateral (bilateral via `Sum` forms) | unilateral | causal filters only | **both, with the convention registry and initial-condition terms (7.2, 7.3, 7.9)** |
| Same `X(z)`, different sequences | one answer (causal) | one answer | one answer | n/a | **policy `Require` / `CausalDefault` / `StableDefault` / `Enumerate` (7.7)** |
| Theorems (initial/final value, Parseval) | formal | formal | formal | n/a | **hypotheses decided, `E16082` on failure (7.8)** |
| Difference equations | via `rsolve` (separate) | `RSolve` (separate) | `filter`, `dsolve` analogues | `lfilter` numeric | **recognised in code, transfer function + IC + stability + hand-off to sequences (7.9)** |
| Stability | n/a | n/a | `isstable` (roots, floats) | via roots | **exact Schur-Cohn / Jury on `Q`, parameter inequalities (7.10)** |
| Filter design / structures | n/a | `ToDiscreteTimeModel` | `bilinear`, `impinvar`, `tf2sos` | `bilinear`, `cont2discrete`, `tf2sos` | **maps with exact warping, structure choice by sensitivity, lattice link (7.11)** |
| Multirate identities | n/a | n/a | toolbox functions, no rewriting | `resample_poly` | **noble identities / polyphase as rewrite rules with ROC (7.14)** |
| Exact integer / rational arithmetic | exact symbolic | exact symbolic | symbolic toolbox | float | **`ExactRing` kernels with plan-time bit bound (7.15)** |
| Numerical inversion | n/a | `InverseZTransform` series | `iztrans` series | n/a | **circle inversion with aliasing bound and smooth-length choice (7.13)** |
| Adjoint / gradient | n/a | n/a | framework-dependent | n/a | **exact adjoint rules (10.1)** |
| Compile-time planning / caching | none | none | none | none | **phase 5.14, query-cached, EBR plans** |
| Peer engines | internal | internal | internal | none | **typed async hand-offs (10)** |

This table characterises typical documented behaviour of other systems for orientation only; it is not a benchmark and the ZST is a design.

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion (the node still reaches rungs 1-2 by hash).
2. **Non-regular constraints** (integer shift, nonzero constant base, unit-modulus exponent, equal window lengths, ROC class, relational guards such as `abs(a) < 1`) are checked in *verify*, not encoded as back-references.
3. **A transform is a pair `(X, ROC)`**: no inverse is returned without an annulus (7.7); the algebraic `X` is never the key alone (6.9).
4. **A convention is never implicit**: every result is stamped with its `ZConvention`; an unlabelled row or atom is `E16084`.
5. **The ROC contains no pole and never a boundary pole** (8.2); sidedness of the terms always matches the annulus.
6. **`z = 0` and `z = inf` follow the support hull**, not the radii (7.7): `u[n + 2]` loses `inf`, `delta[n - 1]` loses `0`.
7. **A sum or convolution without a common annulus has no transform** (`E16082`), never a formal one.
8. **Evaluating `X` outside its ROC is not the transform** (`E16085`).
9. **Theorem hypotheses are decided, not assumed** (final value needs the poles of `(1 - z**(-1))*X` strictly inside the circle; the counterexample `(-1)**n` is a negative stamp).
10. **Exactness is a class**: floats are never published as `ExactRing`; `Asymptotic` results are never mixed into closed forms; `i64` overflow is a plan-time decision.
11. **Stability is decided exactly on `Q`**; on floats a tolerance band returns `Unknown`, not a guess.
12. **The poles of a designed filter are checked on the quantised coefficients**; the structure is chosen by sensitivity, not by habit (7.11).
13. **Catalog defects are repaired, not matched**: the 359 ROC-cut mirror rows are served from the forward row (6.9).
14. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms are found.
15. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; a running filter keeps its state only under an identical structure (12.4).

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog round trip** | for every pair row with concrete constants and its ROC, `Z**(-1){Z x}` returns `x` for all indices of a window (series recount), through a *different* rule set; failures block the tree build |
| **Mirror integrity** | every `MIR` leaf equals its forward row with sides swapped; the 12 non-verbatim and the 359 ROC-cut rows are listed and regenerated; the 18 forward P06.C04 rows without inverse counterpart are listed |
| **ROC algebra** | each rule of 7.7 against direct two-sided sums at random points of the stated annulus; hull rules for `z = 0` / `z = inf`; cancellation enlargement; empty-annulus detection |
| **Uniqueness / enumeration** | rational `X` with `k` pole magnitudes gives exactly `k + 1` candidates; every candidate inverts to a distinct sequence whose forward transform reproduces `X` with that annulus |
| **Property engine** | each wrapper rule vs the defining sum on random catalog sequences; termination on adversarial wrapper stacks (deep shifts, 16 nested scalings) within `ladder_budget`; confluence of shift and scaling (`a**k*z**(-k)*X(z/a)`) |
| **Theorems** | initial/final value, Abel, Parseval against partial sums; the counterexamples of P06.C02 #38 return `E16082`; hull-dependent initial value |
| **Convention algebra** | `A -> C -> A` and `A -> D -> A` are the identity on text and numeric values; unilateral/bilateral re-plan agrees for causal sequences |
| **Recurrences** | detection of LTI / time-varying / nonlinear loops; initial-condition formula vs simulation for orders 1-6; race result equals the exact `Fraction` simulation for `n < 64`; stability verdict vs root computation on random polynomials |
| **Stability** | Schur-Cohn vs Jury vs roots on random exact polynomials (degrees 1..12); marginal and double unit-circle roots classified; parameter inequalities from symbolic Jury match the numeric boundary |
| **Filter design** | bilinear half-power point exact (`abs(H(e**(i*w_c)))**2 = 1/2`); pole map `z = (1 + p*T/2)/(1 - p*T/2)`; warping round trip; impulse-invariance aliasing identity with the half-weight; lattice step-up/step-down inverse pair; quantisation: structure choice stable where the direct form is not |
| **Multirate** | all identities of 7.14 on random sequences (rational and exact integer); noble identities exact; ROC rules `r**(1/L)`, `r**M` |
| **Inverse ladder** | PF vs residue vs series agree for random rational `X` on every candidate annulus; pitfalls 1-5 of I:P03.C03 injected as defects must be caught by the postcondition stamp; circle inversion error equals the aliasing term; smooth-length choice meets `eps` |
| **Exact arithmetic** | bit-exact long division / recurrence vs big-integer reference; overflow bound `n_max` correct for `i64` / `i128` on Fibonacci-type recurrences |
| **Special families** | PGF moments, Euler recursion, Catalan/Delannoy/Dyck/Schroeder numbers vs combinatorial enumeration; asymptotic ratios `-> 1` |
| **Adjoint** | `<A x, y> = <x, A^H y>` for every operator of 10.1 (complex and real-input variants), finite-difference gradient check of recursive layers and of the bilinear design chain |
| **Hand-offs** | each peer request/reply round trip is deterministic; a missed deadline skips an optional rung and raises `E16088` for a mandatory one; a peer SHA change invalidates exactly the dependent plans; cycle guard depth 2 with the IST |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly; the pipe-cut catalog cells rejected by the generator |
| **Async ordering / determinism** | results independent of task completion order; speculative rung races resolve by the fixed rule of 12.6; filter kernels bit-reproducible across lane counts |
| **Incrementality** | editing one function invalidates only its ZST/summary/plan/code (and callers on signature change); a rule patch invalidates only dependents; a default-convention or ROC-policy change invalidates all keyed plans |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Backprop engine (adjoint consumer): [`weights-update-and-backpropagation-engine.md`](../../../engines/weights-update-and-backpropagation-engine.md)
- Rule catalogs and containers: [`z-transforms.md`](./z-transforms.md), [`z-tree-container.md`](./z-tree-container.md), [`inv-z-transforms.md`](../inv-z-transform/inv-z-transforms.md), [`inv-z-tree-container.md`](../inv-z-transform/inv-z-tree-container.md)
- Transform-engine core and model documents: [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md) (sections marked `[TEC]`), [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`gradient-tree-container.md`](../../calculus/grad/gradient-tree-container.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)
- Peer catalogs: [`partial-fractions.md`](../../math/partial-fractions/partial-fractions.md), [`limits.md`](../../calculus/limits/limits.md), [`series.md`](../../math/series/series.md), [`sequences.md`](../../math/sequences/sequences.md), [`residues.md`](../../calculus/residues/residues.md), [`functional-approx.md`](../../math/functional-approx/functional-approx.md), [`fourier-transforms.md`](../fourier/fourier-transforms.md), [`laplace-transforms.md`](../laplacian/laplace-transforms.md), [`mellin-transforms.md`](../mellin-transform/mellin-transforms.md), [`hankel-transforms.md`](../hankel-transform/hankel-transforms.md)
- Peer shadow-tree engines and their compile phases / opcode blocks (all **PENDING CONVENTION**): derivative GST 5.5 (`0x70..0x7F`), integral 5.6 (`0x80..0x8F`), limits 5.7 (`0x90..0x9F`), series 5.8 (`0xA0..0xAF`), residues 5.9 (`0xB0..0xBF`), partial fractions 5.10 (`0xC0..0xCF`), sequences 5.11 (`0xD0..0xDF`), Fourier + inverse 5.12 (`0xE0..0xEF`), Laplace + inverse 5.13 (`0xF0..0xFF`), **Z + inverse 5.14 (`0x0100..0x010F`, this document)**, Mellin 5.15 (`0x0110..0x011F`), Hankel 5.16 (`0x0120..0x012F`), functional approximation 5.17 (`0x0130..0x013F`): [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../../math/series/series-shadow-tree-engine.md), [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), [`partial-fractions-shadow-tree-engine.md`](../../math/partial-fractions/partial-fractions-shadow-tree-engine.md), [`sequences-shadow-tree-engine.md`](../../math/sequences/sequences-shadow-tree-engine.md), [`fourier-shadow-tree-engine.md`](../fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../laplacian/laplace-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../mellin-transform/mellin-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../hankel-transform/hankel-shadow-tree-engine.md), [`functional-approx-shadow-tree-engine.md`](../../math/functional-approx/functional-approx-shadow-tree-engine.md)

## 18.6 Open items

1. **Request spellings** (`ztrans`, `iztrans`, `$zt`), the `ZstConfig.convention` field and the attribute `@zt_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16081..E16088`, the **opcode block** `0x0100..0x010F` (an extended `u16` encoding with an escape prefix, which the interpreter engine does not define yet) and the **phase number** 5.14 have no registry entry.
3. **Permanent id map** (`z-id-map.md`, `z-regex*.csv` and `inv-z-` counterparts) and the proposed banks `0x0014`/`0x0015` are specified (6.8) but not generated; the bank numbers must be reconciled with the Laplace engine's.
4. **Chapter-level routes** (5.4) and the heuristic ROC-class and marker counts are textual; the counts will move when the generator learns more idioms.
5. **Catalog defects found while computing** (not repaired here, since the catalogs and containers are not modified by this specification): (a) **359 of the 367 rows of I:P02.C01 have lost their ROC cell** at an unescaped pipe (dangling comma), so the inverse side of the base table carries no region (handled by the forward-row recovery, 6.9); (b) 12 rows of I:P02.C01 are not verbatim role swaps (activation rows with cut names); (c) **18 rows of Z:P06.C04** (the 10 zero-order-hold rows and 8 PMF / random-process / step rows) have no inverse counterpart in I:P03.C05; (d) the first chapter of each catalog has no heading line of its own (the container names it); (e) the inverse container has 8 duplicate-key groups (312 extra leaves), nearly all the activation mirror rows whose expression cell is a tag text, not a key.
6. **Two-dimensional and matrix-valued stability** is delegated (Reinhardt-domain ROC and the 2-D stability tests of P06.C11, spectral radius for state space): recognised and bound, not specified.
7. **Hilbert-pair, Dirichlet-series, Newton-series and Laplace-Stieltjes links** (P06.C03 #19-24) are bound as `REL` rows and answered by peers; no Z-specific planning.
8. **Exact algebraic coefficients of designed filters** (`tan` of rational multiples of `pi`) need the factor engine's `AlgNum` and are not specified; the bilinear plan is `Float64` otherwise (7.11).
9. **Jury / Schur-Cohn count of roots outside the circle** under floating coefficients: only the three-valued verdict is specified (7.10); a counting algorithm needs the solve engine.
10. **TEC contract with the Fourier engine** (3.2): the six mismatches of 3.2 (convention type, region type, no duality rung, near-empty distribution typing, weaker table symmetry, conjugate-transposed adjoint) must be reconciled with the Fourier engine's table row and with the final text of the Laplace, Mellin and Hankel engines.
11. **Z-specific wire types** `ZstRecurrenceRequest`, `ZstGridRequest`, `ZstRegularRequest`, `ZstLeibnizPlan` (7.9, 10.1, 10.7) are proposals; the sequences and functional-approximation engines may define different ones.
12. **Cost constants** (flop weights, `S_cascade`, `series_len`, `exact_bits_max`, budgets) are design targets to be tuned by the benchmark plan.
13. **Default convention of library calls** (`lfilter`-family: label B, initial conditions) is an assumption of this document that must match `$std::signals`.
14. **Cotangent convention** for complex outputs is the Fourier engine's and must match the derivative GST's complex-gradient convention.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Forward catalog source | `z-transforms.md`, 1276 lines (parser count, as in the container's coverage proof), SHA-256 `d73ab56e0cbe638ca3e6cebd6a8a80f528241b585c0067b927ce5e021d05be2c` |
| Inverse catalog source | `inv-z-transforms.md`, 915 lines, SHA-256 `f3669f893d7b123b5e3861e6b9912e7160d55e5862052904e9c543cc6b343506` |
| Container files (for the automaton key; at the time of writing) | `z-tree-container.md` SHA-256 `33b5c833b0b3035501a7aafc0b23e5c59090f9e217ad8b2650cd0cc46b27223b`; `inv-z-tree-container.md` SHA-256 `00cb538a68488d17bb621b57b6e68e05ad10f99020413223d8d0d544e650effb` |
| Catalog leaves | forward 1118 (587 rows + 531 rules), 23 chapters, 6 parts; inverse 843 (627 rows + 216 rules), 12 chapters, 3 parts; **1961 leaves, 35 chapters** |
| Route totals (section 5.4) | forward `NAM` 318, `TBL` 201, `PRP` 81, `SYS` 78, `MLO` 65, `MUL` 63, `PRB` 62, `ROC` 46, `FLT` 42, `GEN` 36, `MAP` 31, `MDZ` 27, `ALG` 26, `REL` 25, `RFM` 17; inverse `MIR` 367, `TBL` 260, `RLZ` 37, `ASY` 29, `PFE` 28, `CTR` 24, `COM` 24, `SER` 23, `NUM` 20, `PRP` 17, `RFM` 14 |
| Mirror (section 6.9) | I:P02.C01: 367 rows = the forward rows of P01.C02 (32), P02.C02 (6), P03.C02 (5), P04 (318), P05.C01 (6); 355 verbatim role swaps, 12 not; **359 with the ROC cell cut**. I:P03.C05: 235 rows, 202 verbatim role swaps of Z:P06.C04, 33 native; 18 rows of P06.C04 have no counterpart |
| Key collisions | forward: 1117 distinct keys over 1118 leaves (1 shared); inverse: 531 distinct over 843 (8 shared, 312 extra: activation mirror rows keyed by name); forward **reverse** keys over the 269 non-activation pair rows: 251 distinct `X(z)` texts (16 shared, 18 extra), 265 distinct `(X, ROC class)` keys (4 shared) |
| ROC classes (forward non-activation pair rows, 269, heuristic) | exterior 201, interior 22, annulus 15, plane / punctured plane 25, none stated 6; P06.C04 (220): 163 / 19 / 14 / 24 |
| Activation tags (forward `NAM`, 318) | CZT/FFT sampled sum 132, Lerch/polylog series 87, piecewise-linear rational 50, closed series over `k` 23, fractional difference 6, other 20 |
| Marker counts (heuristic) | ROC text: forward 642 / inverse 622; stability / Jury / Schur 37 / 11; bilinear / Tustin 16 / 2; polyphase / up-down-sampling 22 / 3; generating function 37 / 19; DTFT / unit circle 38 / 17; 2-D 20 / 0; initial/final value 7 / 1 |
| `RegexSet` capacity check | 269 forward + 260 native inverse = 529 flat-matchable pair rows vs `max_set_patterns` 4096 -> 1 shard; 747 rule leaves structural; 318 `named` leaves use `name-*` patterns only |
| Permanent-id plan | forward 23 blocks `0x00..0x16` (233 free); inverse 13 blocks `0x00..0x0C` (I:P02.C01 takes two; 243 free); banks `0x0014` / `0x0015` proposed |
| Compile phase / opcodes / errors | phase 5.14; opcode block `0x0100..0x010F` (16 ops, 12.5); errors `E16081..E16088` (all defined) |
| Parser | `regen.parse` helper (read-only import) for both catalogs; classification, mirror, collision and ROC-class scripts in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3 (`python3 -I`), no third-party libraries; results quoted in sections 5, 7, 10 and 17 (series sums to 400-4000 terms, exact `Fraction` and big-integer arithmetic, unit-circle midpoint integrals, direct DFTs, central differences) |

The route classification and the marker / ROC-class counts are **heuristic text classifications**, not semantic proofs; they exist to make the automatic-versus-bound split explicit and reproducible. Regenerate this record whenever either catalog changes (the SHA-256 values are embedded above).
