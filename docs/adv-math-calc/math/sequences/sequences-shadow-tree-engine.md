# SEQUENCES SHADOW TREE (`SQT`) — AST-ALIGNED SEQUENCE DETECTION, RECURRENCE SOLVING, LIMIT / ASYMPTOTIC / SUMMATION / ACCELERATION / PERIODICITY PLANNING, REGEX-DRIVEN RULE MATCHING & ASYNC EXACTNESS-STAMPED RESULT COMPILATION

- **NOTE**: This specification defines a **second tree built alongside the AST**: the **Sequences Shadow Tree (SQT)**. It is the sequence analogue of the Gradient Shadow Tree ([`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), "GST") and the sibling of the Integral Shadow Tree ([`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), "IST"), the Limit Shadow Tree ([`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), "LST"), the Residue Shadow Tree ([`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), "RST") and the Series Shadow Tree ([`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md), "SST"); the SST and IST are the finished models for the section numbering 1-19 used here. It is **index-aligned with the AST** of [`compilation-engine.md`](../../../engines/compilation-engine.md) (`SqtNodeId == AstNodeId`, both `u32` arena ids; also built from the Tier-1 bytecode / `$eval` text of [`interpreter-engine.md`](../../../engines/interpreter-engine.md)). It **traverses every expression, assignment, statement, recursive function, generator and accumulation loop inside every function and class** in which a **sequence** is defined or asked about (explicit term formula, recurrence, system of recurrences, iterated map, implicit definition, property-defined sequence, generator, `$for`/`$while` accumulation), **detects** the sequence and its index variable, **matches** each node against the **Sequence Tree** rule catalog ([`sequence-tree-container.md`](./sequence-tree-container.md), which indexes all 1255 entries of [`sequences.md`](./sequences.md)) using the **`$std::regex` engine** ([`regex-parser-engine.md`](../../../engines/regex-parser-engine.md)) for multi-pattern, fusion and textual matching, **plans** five cost-ordered ladders (closed form / recurrence solving **R**, limits and asymptotics **L**, summation **S**, transformation and acceleration **T**, cycles and periodicity **C**, plus the function-sequence ladder **F**) and produces **sequence plans** whose every result carries an **exactness grade** (exact integer, exact rational, exact algebraic, symbolic, asymptotic, enclosure, floating), the **domain of the index** on which it holds, and a **verification stamp**.
- **NOTE**: Everything is **asynchronous by default** (per-function `$async` queries, level-wavefront matching lanes, `$handle` data-flow between callee summaries and between the cooperating engines of section 10). The only synchronous gates are the ones that already exist in the host engines (module DAG gate, symbol-table epoch commit, the atomic publish of a finished plan).
- **NOTE**: All coding conventions strictly adhere to the **`$xxx`** standard (`$_..._$`, `_$`, `$_`). Phase-0 engine dunders appear only at top level and are only *consumed* here; **this specification introduces no new dunders**. In the state machine every individual state is an individual `$struct: $state_*`.
- **NOTE**: Items marked **PENDING CONVENTION** use spellings the repository conventions do not list yet (the host engine documents use the same marker). Numbers marked *computed* were produced by parsing `sequences.md` with the helper parser used for the sibling engines (section 19); *target* numbers are design budgets to be asserted by the benchmark plan (section 18.4), **not measurements**. Numeric values in the worked examples (section 17) were checked in pure Python (exact `fractions` and `int` arithmetic for recurrences, periods and certificates, `decimal` for the Newton error ratios, IEEE doubles where a floating claim is made); **nothing in this specification was compiled or run** apart from those checks.
- **NOTE**: The classification columns of section 5.4 (`rconv`, `lrs`, `clrs`, ...) are a **heuristic text classification** of catalog entries (by chapter, group and keyword), not a semantic proof (same status as the `class` columns of the GST, IST, LST and SST). Soundness never rests on them: every result is stamped (section 8.4), and no limit, closed form or period is ever derived from a class label.
- **NOTE**: **Reconciliation with the SST.** The SST ([`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md) 10.5, open item 5) defined `SeqLimitRequest`, `SeqLimitReply` and `SeqInfoRequest` as *PENDING CONVENTION* until this engine exists. This document adopts those three layouts **unchanged** as the canonical sequences-engine hand-off (section 10.4, `view = 1`), adds the missing `SeqInfoReply`, and defines the native `SeqRequest` / `SeqReply` superset. The SST's rung Y9 (acceleration) and its `PartialSums` / `Generating` requests are served here (10.4); the SST keeps series, regions and summability.

- **NOTE**: The catalog gained the part FALLBACK AND APPROXIMATION METHODS after the computed counts and the catalog SHA of the first version of this specification were produced; the catalog now has 1444 leaves, and the counts in this specification refer to the catalog before that part (refreshed SHA-256 `f96b9837dce1...`).
---

# 1. PURPOSE, GOALS & POSITION IN THE PIPELINE

## 1.1 The problem

A user writes ordinary Vetra: functions, classes (`$cls` with `$param` fields), assignments, expressions, recursive functions (`fib(n - 1) + fib(n - 2)`), loops that iterate a state (`(a, b) <- (b, a + b)`, `x <- x - f(x)/fdash(x)`, `m <- b*m + (1 - b)*g`), generators that `$yld` terms, accumulation loops, calls into `$std::advmath` (number theory, combinatorics, series-approx) and `$std::math`. Somewhere a **sequence question** is asked: the **n-th term in closed form** or in `O(log n)` operations instead of `O(phi**n)`; the **solution of a recurrence** (constant coefficient, first order, P-recursive, divide-and-conquer, nonlinear with a known invariant); the **generating function** (ordinary, exponential, Dirichlet) of a sequence, or a **coefficient extraction**; the **limit, `limsup`, `liminf`, rate and order of convergence** of a sequence or of an iteration; the **asymptotics** `a_n ~ c rho**n n**alpha`; a **partial sum or product** in closed form; a **transformation** that accelerates a slowly convergent sequence (Aitken, Shanks/Wynn, Richardson, Euler, Levin) and *whether it is allowed to*; the **eventual period** of a sequence on a finite state space (Pisano periods, linear congruential generators, Collatz-type maps); the **mode of convergence** of a sequence of functions. Evaluating these dynamically (running the recursion, iterating until "it stops changing", extrapolating from ten terms) costs run time, repeats symbolic work, silently overflows machine integers, and, worst, returns a *guess*: a closed form fitted to ten terms, a limit read off a plateau, a period inferred from a short prefix. A **compile-time shadow tree** does the detection, matching and technique search *once per function*, caches the verified result and lets every later call execute a precomputed plan: a closed form with its index domain, a matrix-power or fast-doubling kernel with an overflow bound, a limit with its certificate, a period with the reduction `n mod period`.

The defining difference from differentiation, integration, limits and series: **a sequence result is a function on a discrete domain, and three things travel with it that no continuous operation has.** (1) The **index domain**: a closed form is valid from an index `n0` on (`round(n!/e)` fits the derangement numbers only for `n >= 1`; Binet's formula extends to `n < 0` by running the recurrence backwards, `F(-n) = (-1)**(n+1) F(n)`, but a closed form with `(-1)**n` replaced by `cos(pi n)` or by a floating `phi**n` changes meaning off the integers). (2) The **exactness grade**: the same sequence has an exact bigint evaluation, an exact algebraic closed form (Binet over `Q(sqrt 5)`), and a floating evaluation that is *wrong* from a computable index on (`round(phi**n / sqrt 5)` in IEEE doubles first fails at `n = 71`, example 17.7). The plan states which one it returns and the first index at which a cheaper form stops being exact. (3) The **failure to be a function of data**: a sequence is defined, not sampled; a recurrence solution is *proved* (induction certificate) and never *fitted*. Berlekamp-Massey on initial terms produces a **candidate** recurrence; only a proof (or the definition itself) licenses a closed form. A **conjecture is a labelled outcome** (`Collatz`-type maps, Skolem-type zero questions beyond the decided orders, 7.12), never a result.

## 1.2 Goals (priority order)

| # | Goal | Mechanism (section) |
| :-: | :--- | :--- |
| 1 | **Never a wrong or unqualified sequence result** | every result is stamped (induction certificate, exact first-`N`-terms check, rigorous enclosure, proven non-existence of a limit); index domain, exactness grade and the first index of any cheaper form's failure travel with it (8) |
| 2 | **Fast** | exact `O(1)` perfect-hash table lookup on the canonical definition text first; recurrence class by regex flat line; ladders ordered by cost; strength reduction of exponential recursion to `O(log n)` kernels (6, 7, 9) |
| 3 | **Honest about the boundary** | the decided classes of the recurrence ladder are stated exactly (7.4: constant-coefficient linear, first order, hypergeometric via Petkovsek, d'Alembertian; P-recursive solutions beyond them are reported as `RecurrenceOnly`, never as "no closed form"); `Inconclusive` is a labelled verdict, never `Divergent` (7.6) |
| 4 | **Low compute** | hash-consed CSE of sequence definitions, structure/instance two-level plan cache (9.3), one closed form answers `Term`, `Limit`, `PartialSum`, `Period` requests of the same definition, accumulation loops replaced by closed forms with an overflow guard |
| 5 | **Async everywhere** | per-function query tasks, level-wavefront matching lanes, `$handle` data-flow to peer engines (10, 12) |
| 6 | **Exhaustive** | every sequence-requesting construct class of 5.1 is handled; every one of the 30 catalog chapters is bound in 5.4 |
| 7 | **Safe** | untrusted `$eval` text matched with the linear-time regex engine only; typed errors `E16041..E16048`; budgets on every search loop (recurrence order, bigint size, exact-evaluation horizon, ladder budget) |
| 8 | **Deterministic** | node numbering from AST ids, sorted sets, deterministic PRNG seeds for point checks and stochastic spot checks, no completion-order dependence (12.6) |

## 1.3 Where the SQT sits

New compile phase **5.11 "Sequences Shadow"** (**PENDING CONVENTION**: phase number from the fixed allocation table below; the GST occupies 5.5, the IST 5.6, the LST 5.7, the SST 5.8, the RST 5.9, the partial-fractions engine 5.10) between *borrow / lifetime checking* (phase 5) and *decorator expansion + monomorphization* (phase 6). It runs on the **typed, checked AST** (types, integer widths, constants known) and runs again after monomorphization for generic functions (one SQT per instantiation, like VIR). It **needs** the derivative GST (monotonicity of the real extension, fixed-point multiplier `g'(x*)`, Newton order), the limits engine (real-variable transfer, ratio/root limits), the series engine (summation of series, radius of generating functions, summability, ladder-Y decisions), the residue engine (Darboux / transfer coefficient asymptotics, residue coefficient extraction), the partial-fractions engine (rational generating functions and summands), the functional-approximation tree (Pade, Shanks, Wynn) and the Z engine (a rational generating function *is* a Z-transform in `1/z`). It is **needed by**: the LST (rung 12: sequence limits), the SST (`limsup`, monotone thresholds, holonomic coefficient recurrences X4, acceleration Y9, partial sums), the Z engine (recurrence solving, inverse Z by coefficient extraction), the transform engines (summatory functions of Dirichlet series) and every engine that needs the asymptotic growth of a coefficient sequence. The engines reference each other's summaries, never each other's internals.

Compile-phase and opcode allocation (**PENDING CONVENTION**, fixed table shared by all adv-math-calc engines):

| Engine | Phase | Opcode block | Error block |
| :--- | :-: | :--- | :--- |
| derivative GST | 5.5 | `0x70..0x7F` | (existing) |
| integral (IST) | 5.6 | `0x80..0x8F` | `E16001..E16008` |
| limits (LST) | 5.7 | `0x90..0x9F` | `E16011..E16018` |
| series (SST) | 5.8 | `0xA0..0xAF` | `E16031..E16038` |
| residues (RST) | 5.9 | `0xB0..0xBF` | `E16021..E16028` |
| partial fractions | 5.10 | `0xC0..0xCF` | `E16051..E16058` |
| **sequences (SQT, this spec)** | **5.11** | **`0xD0..0xDF`** | **`E16041..E16048`** |
| Fourier (+inverse) | 5.12 | `0xE0..0xEF` | `E16061..E16068` |
| Laplace (+inverse) | 5.13 | `0xF0..0xFF` | `E16071..E16078` |
| Z (+inverse) | 5.14 | `0x0100..0x010F` (extended u16 block) | `E16081..E16088` |
| Mellin | 5.15 | `0x0110..0x011F` | `E16091..E16098` |
| Hankel | 5.16 | `0x0120..0x012F` | `E16101..E16108` |
| functional approximation | 5.17 | `0x0130..0x013F` | `E16111..E16118` |

| # | Phase (compilation-engine section 1.4) | SQT involvement |
| :-: | :--- | :--- |
| 4 | Type inference + trait resolution + const-eval | provides node types, **integer widths** (`i32`, `i64`, `u64`, bigint, rational, `f64`), constants, `$const` values, parameter ranges, integer-valued index detection |
| 5 | Borrow / lifetime checking | ownership facts (loop-state purity, no aliasing writes to `$param` fields read by a term, accumulator read only by its own update) |
| 5.5 - 5.10 | Gradient, Integral, Limit, Series, Residue, Partial-fractions Shadow | peers (10): real-extension derivatives, tails and Euler-Maclaurin integrals, limits, series sums, singularities, rational decompositions |
| **5.11** | **Sequences Shadow (this spec)** | **detect sequences, build SQT, match rules, plan ladders, verify** |
| 6 | Decorator/macro expansion, monomorphization | re-key SQT per instantiation |
| 7 | VIR construction | consumes the plan: emits the `seq.*` VIR group (13.2) |
| 8 | Optimization | existing passes run on the emitted kernels (matrix power, fast doubling, closed forms, period reduction) |
| interp. | Tier-1 bytecode / Tier-2 stencil / Tier-3 sea-of-nodes | `SEQ_*` ops and kernels (12.5) |

```mermaid
flowchart LR
    SRC["Source / $eval text"]
    AST["Typed AST<br/>(arena, u32 ids)"]
    SQT["Sequences Shadow Tree<br/>(SoA, same ids, definitions)"]
    ST["Sequence Tree<br/>(rule catalog, PHF)"]
    RX["$std::regex RegexSet<br/>(fusion + text + family)"]
    LAD["Ladders R / L / S / T / C / F<br/>(plan + cost model)"]
    PEERS["Peer engines<br/>deriv GST / limits / series / residues / PF / func-approx / transforms"]
    PLAN["SeqPlan<br/>(closed form / kernel + domain + exactness + stamp)"]
    VIR["VIR seq.* / Tier-1..3 JIT"]

    SRC --> AST --> SQT
    ST <--> SQT
    RX <--> SQT
    SQT --> LAD <--> PEERS
    LAD --> PLAN --> VIR
```

## 1.4 What "SQT" adds on top of existing pieces

| Existing piece | What it already provides | What the SQT adds |
| :--- | :--- | :--- |
| AST (compilation-engine section 2.2) | typed program structure | a parallel sequence-oriented annotation tree (definition kind, index variable, recurrence order, domain, exactness) |
| Sequence Tree (`sequence-tree-container.md`) | rule lookup by head/shape, `SequenceEmitter` / `RecurrenceSolver` contract, `.vseq` | the **traversal that detects the sequence and asks the right question for every node**, the recurrence-solving ladder with exact repeated-root handling, a decided boundary, closed-form verification by induction, limit/asymptotic/summation/acceleration/period planning with validity conditions, integer-valued guards, cross-engine hand-offs |
| Limits engine (LST) | limits of expressions, sequence transfer and Stolz-Cesaro (its rung 12) | the *sequence-native* techniques: recurrence limits and rates, Poincare-Perron and Birkhoff-Trjitzinsky growth, `limsup`/`liminf` by residue-class subsequences, iteration order of convergence; the LST keeps expression limits and calls here for definitions |
| Series engine (SST) | convergence ladder Z, summation decisions S1-S8, summability, regions | partial sums of recurrence sequences, generating functions as the bridge object, the sequence transformations of catalog part P10 |
| Regex engine | linear-time multi-pattern matching, `RegexSet`, streaming | the compiled **definition-pattern automaton** and the `$eval` sequence lexer (`a_(n-1)`, `T(n/2)`, `sum_(k=0..n)`, `C(n, k)`, `n!`, `~`) |

---

# 2. TERMINOLOGY & DELIVERABLES

| Term | Meaning |
| :--- | :--- |
| **SQT** | Sequences Shadow Tree: SoA arrays indexed by `AstNodeId`, one annotation record per *sequence-region* node |
| **Sequence definition (`SqDef`)** | The canonical object detected in the program: kind (explicit, recurrence, system, iterated map, implicit, property, generator, accumulation, divide-and-conquer, piecewise by residue class, subsequence), order, initial values, base cases, forcing term, coefficient class, integer type (4.4, 4.5) |
| **Request** | A node asking for a sequence result: kind (term, closed form, recurrence solution, generating function, limit, `limsup`/`liminf`, asymptotics, growth class, monotone/bounded, convergence order, partial sum, product, acceleration, period, named lookup, identity, difference-calculus transform, function-sequence mode, stochastic limit), index variable(s), domain, wish (`Symbolic`, `Value`, `Both`), policy |
| **Sequence region** | The sub-DAG below a request: all nodes that depend on the index variable or on a reference to the sequence being defined. Only region nodes get an `SqtNodeHot` record |
| **Shift reference** | A use of the sequence itself at a shifted index (`a_(n-1)`, `f(n - 2)`, `T(n/2)`); canonical symbol `Xk` for shift `-k`, `Xh<b>` for the divide-and-conquer argument `n/b` (6.3) |
| **Order `k`** | Number of initial values a recurrence needs (largest backward shift); the order of a system is the size of its state vector |
| **Characteristic polynomial** | `chi(x) = x**k - c_1 x**(k-1) - ... - c_k` of a constant-coefficient linear recurrence; roots carried exactly (rational, algebraic by minimal polynomial, or as a `RootSum`) with multiplicities (7.2) |
| **Index domain** (`SqDomain`) | Where a result holds: `n >= n0`, all integers, a set of residue classes, eventually (`n >= N0`, proved or not), a finite range, a subsequence; plus an exception list and the negative-index extension kind (8.2) |
| **Exactness grade** | `ExactInt`, `ExactRat`, `ExactAlg`, `ExactSym`, `Asymptotic`, `Interval`, `Float`, `Statistical` (8.3); never silently lowered |
| **Cheap-form horizon `N_ok`** | The largest index up to which a cheaper evaluation (floating closed form, machine-integer kernel) agrees with the exact value; computed, not assumed (7.15) |
| **Growth class** | `Bounded`, `PolyLog`, `Poly`, `Exp` (`rho**n` times polynomial), `Factorial`, `SuperExp`, `Tower` with the leading constants when decided (7.6) |
| **Class symbol** | The matched state of a node after bottom-up matching (a catalog leaf, a fusion state, or a placeholder `N/C/X/Y/L/F/G/H/P/R/S/...`) |
| **Flat line** | ASCII line describing one node for the regex matcher: head/arity + child class symbols (6.3) |
| **Fusion** | Recognition of a multi-node composite (e.g. `x_n - f(x_n)/f'(x_n)`, `2*T(n/2) + n`, the Aitken window quotient) as one catalog leaf or rule instance |
| **Ladders R / L / S / T / C / F** | Fixed cost-ordered technique lists: **R** closed form / recurrence solving (7.2-7.5), **L** limits and asymptotics (7.6-7.9), **S** summation (7.10), **T** transformation and acceleration (7.11), **C** cycles and periodicity (7.12), **F** sequences of functions and stochastic sequences (7.13); each rung returns a verified result, a reduced sub-request, a hand-off, or `Pass` |
| **Plan (`SeqPlan`)** | Execution-ready description: closed form / kernel / period reduction, domain, exactness, stamp, overflow horizon |
| **Stamp (`SqStamp`)** | Verification evidence: `Tabulated`, `TermsChecked`, `PointChecked`, `Certified`, `Certificate`, `ProvenNoLimit`, `Unverified` (8.4) |
| **Summary (`FunctionSeqSummary`)** | Interprocedural abstraction of a function that defines, consumes or requests sequences |
| **Hand-off** | An `$async` call to a peer engine with a typed request and a typed reply (section 10) |

**Deliverables per function / class method:** (1) `SQT` annotation arrays and the `SqDef` table, (2) `FunctionSeqSummary`, (3) one `SeqPlan` per request, (4) emitted code (VIR / bytecode / kernels) cached by content hash.

---

# 3. DATA MODEL

```vetra
$enum: SqReqKind : u8 {
    None = 0, Term = 1,                  # a_n at a symbolic or concrete index (value, mod m, or closed form)
    ClosedForm = 2, Recurrence = 3,      # closed form of an explicit/loop/iteration definition; solve a recurrence relation
    GenFunc = 4,                         # OGF / EGF / DGF of the sequence, or coefficient extraction [x**n] A(x)
    Limit = 5, LimSup = 6, LimInf = 7,   # finite / infinite / DNE verdict with certificate
    Asymptotic = 8, Growth = 9,          # a_n ~ c rho**n n**alpha (ln n)**beta ... ; growth class and Theta / O / Omega
    Monotone = 10,                       # monotone / bounded / eventually-sign from a PROVED index N0
    ConvOrder = 11,                      # order q and rate C of an iteration x_(n+1) = g(x_n) (Banach, Newton, secant, ...)
    PartialSum = 12, Product = 13,       # s_n = sum_(k<=n) a_k in closed form (a function of n), finite product
    Accelerate = 14,                     # apply a sequence transformation (Aitken, Wynn, Richardson, Euler, Levin, CVZ) with validity
    Period = 15,                         # eventual period and pre-period; Pisano period; reduction n mod period
    NamedLookup = 16, Identity = 17,     # catalog / registry lookup of a named sequence; prove or refute a_n = b_n for all n >= n0
    Transform = 18,                      # difference calculus: Delta, nabla, antidifference, binomial / Stirling / Euler transform, Newton series
    FunctionSeq = 19,                    # sequence of functions f_n: pointwise, uniform, L**p, a.e. limits; interchange guards
    Stochastic = 20                      # random walk, Markov chain, martingale, ergodic average, schedule: law / a.s. limit statements
}

$enum: SqDefKind : u8 {
    Explicit = 0, Recurrence = 1, System = 2, IteratedMap = 3, Implicit = 4, Property = 5,
    Generator = 6, Accumulation = 7, DivideConquer = 8, Piecewise = 9, Subsequence = 10, Opaque = 15
}

$enum: SqCoefClass : u8 { Const = 0, Poly = 1, Rational = 2, Nonlinear = 3, ShiftScaled = 4, Mixed = 5 }   # coefficients of the recurrence in n; ShiftScaled: T(n/b) arguments

$enum: SqNodeKind : u8 {
    Constant   = 0,   # no dependence on the index or on the sequence: factors out
    Index      = 1,   # depends on the index n only (a term of the explicit part or of the forcing term)
    SeqRef     = 2,   # reference to the sequence being defined at a shifted index (a_(n-k), T(n/b))
    Parameter  = 3,   # depends on a $param field or a symbolic parameter, not on n
    PiecewiseQ = 4,   # parity / residue / threshold / ternary / $match on the index: per-piece plans
    Arithmetic = 5,   # integer-valued arithmetic function of the index: floor, %, //, popcount, digit sum, phi, sigma, mu, gcd (never extended to real x)
    RealExt    = 6,   # smooth function of n with a real-variable extension f(x): transfer to the limits/derivative engines is allowed
    Random     = 7,   # random draw / noise term: Stochastic request only
    Opaque     = 8    # foreign / unknown callee without summary: needs @seq_rule or the exact-evaluation rung
}

$enum: SqMatchSource : u8 {
    None = 0, PhfExact = 1, RegexFusion = 2, RegexText = 3, NamedClass = 4, Structural = 5, UserRule = 6,
    Handoff = 7,          # result came from a peer engine (limits, series, residues, PF, func-approx, Z, solve, matrix)
    Exact = 8             # exact evaluation / certified enclosure rung, flagged
}

$enum: SqTechnique : u8 {                        # ladder rungs; section 7
    # ladder R (closed form, recurrence solving)
    Table = 0, LinearConst = 1, GenFunc = 2, MatrixPower = 3, FirstOrder = 4, Holonomic = 5, DivideConquer = 6,
    NonlinearInvariant = 7, ImplicitSeq = 8, ExactEval = 9,
    # ladder L (limits, asymptotics)
    TableL = 16, GrowthCompare = 17, Transfer = 18, MonotoneBounded = 19, StolzCesaro = 20, CesaroMeans = 21,
    FixedPoint = 22, DominantRoot = 23, Singularity = 24, Subsequence = 25, Squeeze = 26, NumericL = 27,
    # ladder S (summation of sequences)
    TableS = 32, LinRecSum = 33, AntiDifference = 34, AbelParts = 35, GFConvolution = 36, EulerMaclaurin = 37, NumericS = 38,
    # ladder T (transformation, acceleration)
    Aitken = 48, Wynn = 49, Richardson = 50, EulerTransform = 51, Levin = 52, CVZ = 53, Steffensen = 54, SummabilityT = 55,
    # ladder C (cycles, periodicity)
    CompanionOrder = 64, Brent = 65, Automatic = 66, SkolemStructure = 67,
    # ladder F (function sequences, stochastic)
    Pointwise = 80, Uniform = 81, MTestDini = 82, LpMode = 83, MarkovMatrix = 84, StochasticLimit = 85,
    None = 255
}

$enum: SqExactness : u8 { ExactInt = 0, ExactRat = 1, ExactAlg = 2, ExactSym = 3, Asymptotic = 4, Interval = 5, Float = 6, Statistical = 7 }
$enum: SqDomainKind : u8 { FromN0 = 0, AllIntegers = 1, Residue = 2, Eventually = 3, Finite = 4, Subseq = 5 }
$enum: SqLimitKind : u8 { Finite = 0, PlusInf = 1, MinusInf = 2, UnsignedInf = 3, DoesNotExist = 4, Oscillating = 5, Undetermined = 6, Mode = 7 }   # same vocabulary as the LST LimValueKind
$enum: SqVerdict : u8 { Converges = 0, Diverges = 1, Inconclusive = 2, NotApplicable = 3 }                                                 # 7.6; Inconclusive is never Diverges
$enum: SqGrowthClass : u8 { Bounded = 0, PolyLog = 1, Poly = 2, Exp = 3, Factorial = 4, SuperExp = 5, Tower = 6, Oscillating = 7 }
$enum: SqClosedDecided : u8 { Undecided = 0, ClosedForm = 1, RecurrenceOnly = 2, NoneInClass = 3 }   # NoneInClass: proved absent from the NAMED class (e.g. no hypergeometric solution), never "no closed form"
$enum: SqAccelKind : u8 { Aitken = 0, Wynn = 1, Shanks = 2, Richardson = 3, Euler = 4, VanWijngaarden = 5, Levin = 6, Rho = 7, Theta = 8, CVZ = 9, Steffensen = 10, Anderson = 11 }
$enum: SqConvMode : u8 { Linear = 0, Logarithmic = 1, Superlinear = 2, Quadratic = 3, HigherOrder = 4, Alternating = 5, Oscillatory = 6, NonConvergent = 7 }
$enum: SqWish : u8 { Symbolic = 0, Value = 1, Both = 2 }
$enum: SqPolicy : u8 { Exact = 0, FixedHorizon = 1, ByTolerance = 2, Adaptive = 3 }                 # 8.3
$enum: SqStampKind : u8 { Unverified = 0, Tabulated = 1, TermsChecked = 2, PointChecked = 3, Certified = 4, Certificate = 5, ProvenNoLimit = 6 }

$enum: SqFlag : u16 {
    InRegion = 1, Fused = 2, Cached = 4, HasParam = 8, FromText = 16, Linear = 32, Homogeneous = 64, IntegerValued = 128,
    Periodic = 256, Alternating = 512, Positive = 1024, Monotone = 2048, Hypergeometric = 4096, Overflow = 8192, Reserved = 32768
}

# ---------------- per-node hot record: 16 bytes, SoA physical layout ----------------
$struct: SqtNodeHot {
    u32 rule;            # Sequence Tree leaf ordinal (RuleRef.leaf) or 0xFFFFFFFF
    u16 class_sym;       # matched class symbol (leaf class id / fusion state / placeholder id)
    u8  node_kind;       # SqNodeKind
    u8  match_source;    # SqMatchSource
    u32 result_slot;     # index into the plan's result table (0xFFFFFFFF = none)
    u16 flags;           # SqFlag bitset
    u8  technique;       # SqTechnique that produced the result
    u8  height;          # bottom-up height (matching wavefront level), saturating at 255
}

$struct: SqtNodeCold {   # sparse, only for debugging / diagnostics
    u32 fusion_root;     # for Fused nodes: id of the node that roots the fused composite
    u32 def_slot;        # index into the SqDef table (0xFFFFFFFF = none)
    u16 guard_note;      # DomainGuard id from the Sequence Tree, if any (index range annotation of the leaf)
    str note;            # human-readable match/ladder trace (--emit=seq-trace only)
}

$struct: SqDomain {      # where the result holds (8.2)
    u8  kind;                        # SqDomainKind
    i64 n0; i64 n1;                  # first / last index (n1 = I64_MAX: unbounded above)
    u32 modulus; $arr[u32] residues; # Residue: valid on n = r (mod modulus) for r in residues
    $arr[i64] exceptions;            # isolated indices excluded from the closed form (e.g. n = 0 for a row stated for n >= 1)
    u8  n0_proved;                   # Eventually: 1 only if the threshold N0 was established, not assumed
    u8  negative_ext;                # 0 none; 1 by running the recurrence backwards (last coefficient invertible); 2 by analytic extension (stated)
}

$struct: SqDef {         # a detected sequence definition (4.4)
    u8  kind;                        # SqDefKind
    u16 order;                       # recurrence order / state size (<= SqtConfig.order_max)
    u8  coef_class;                  # SqCoefClass
    u8  linear; u8 homogeneous;      # SqFlag mirrors
    u8  int_width;                   # 0 unbounded bigint, 8/16/32/64 signed, 0x88/0x90/0xA0/0xC0 unsigned, 0xFF rational, 0xFE float64
    u32 index_var;                   # AST node of the index variable (n)
    u32 body;                        # hash-cons id of the defining expression F(n, X1..Xk)
    $arr[u32] initial;               # initial values a_n0 .. a_(n0+k-1) (expression handles)
    $arr[u32] base_cases;            # extra base cases (e.g. T(1) = 1 for divide-and-conquer)
    u32 forcing;                     # g(n) of an inhomogeneous linear recurrence (0 = none)
    u64 struct_key;                  # canonical hash of (kind, order, body without initial values)   -> structure cache
    u64 inst_key;                    # struct_key + initial values + n0 + int_width                   -> instance cache
}

$struct: SqBound {       # the guarantee behind an asymptotic / limit / tail statement
    u8  kind;            # 0 none, 1 exact identity, 2 eventual inequality with proved N0, 3 geometric majorant, 4 integral comparison, 5 Euler-Maclaurin, 6 first omitted term, 7 Poincare-Perron (ratio limit proved), 8 Darboux/transfer (singularity proved)
    i64 n_from;          # first index from which the bound holds (the proved threshold N0)
    f64 const_c;         # leading constant of a ~ / O / Theta statement (NaN if unknown)
    u8  rigorous;        # 1 only if every hypothesis is PROVED, including n_from
    u32 expr;            # symbolic bound handle (0 if numeric only)
}

$struct: SqStamp {
    u8  kind;            # SqStampKind
    u16 n_terms;         # terms compared exactly (TermsChecked: first N terms; target N = max(2*order + 8, 32))
    u8  n_points;        # floating/asymptotic check points (PointChecked)
    f64 max_rel_err;     # worst observed relative error of a floating check
    u32 peer_plan;       # peer engine plan handle used by the stamp (0 = none)
    u64 seed;            # deterministic seed (node id, plan hash)
}

$struct: SqStep {        # one ladder step recorded in the plan (trail)
    u32 node; u32 rule; u8 technique; u8 status;      # status: 0 applied, 1 reduced, 2 handoff, 3 passed, 4 inconclusive
    u32 child_request;   # request id of the reduced sub-request (or 0)
}

$struct: SeqResult {
    u32 expr;                       # handle of the closed-form expression (0xFFFFFFFF for kernel-only / enclosure-only)
    SqDomain domain;                # index domain of the result
    u8  exactness;                  # SqExactness
    u8  closed_decided;             # SqClosedDecided
    u8  limit_kind;                 # SqLimitKind for limit requests
    u8  verdict;                    # SqVerdict for convergence-type requests
    u8  growth;                     # SqGrowthClass
    i64 period; i64 preperiod;      # Period requests (0 = not periodic / undecided)
    i64 n_ok;                       # cheap-form horizon (7.15): last index where the returned cheap form is exact (I64_MAX = always)
    SqBound bound;                  # guarantee for asymptotic / limit statements
    SqStamp stamp;
    f64 value; f64 err_bound;       # numeric value + bound (NaN when symbolic only)
    u8  err_is_rigorous;            # 1 only for bounds with SqBound.rigorous = 1
    $arr[SqStep] trail;             # technique trail (deterministic order)
}

$struct: SeqPlan {
    u64 plan_hash;                  # content hash of (inst_key, request, wish, domain, policy, dtype, rules_sha, O-level)
    u8  req_kind;                   # SqReqKind
    u32 n_results;
    $arr[SeqResult] results;        # post-order; the last one answers the request
    u64 cost_estimate;              # model units (9.2)
    u32 handoffs_issued;            # peer-engine calls made while planning
}

$struct: FunctionSeqSummary {
    u64 def_id;
    $arr[u32] requests;             # request node ids inside the function
    $arr[u32] defs;                 # SqDef slots detected in the function
    $arr[u8] depends_on_param;      # bit matrix: result i depends on $param/input j
    u8  term_class;                 # if the function is used as a term: class tag (G geometric, H hypergeometric, P polynomial, ...)
    u8  recursive;                  # participates in an SCC
    u64 plan_handle_hash;
}
```

**Physical layout.** As in the GST: all SQT arrays are *parallel arrays over region-dense indices*. The build step assigns each sequence-region node a dense index (`region_idx[ast_id]`, `0xFFFFFFFF` = not in a region), so memory scales with the sum of definition sizes, not with the AST. `SqtNodeHot` is 16 bytes = 4 per cache line; the matcher reads only this array. `SqDef` records and characteristic-polynomial / root data live in a **definition arena** (hash-consed by `struct_key`, so every `fib` with the same coefficients shares one root set). `SeqResult` records are sparse (one per request plus one per reduced sub-request).

---

# 4. TRAVERSAL ENGINE

## 4.1 The six stages

| Stage | Name | Work | Parallel grain | Output |
| :-: | :--- | :--- | :--- | :--- |
| A | **Detect / Classify** | Walk the typed AST iteratively (explicit stack, post-order); find request nodes **and sequence definitions** (recursive functions, state-update loops, generators, accumulation loops); canonicalize shifts; assign `node_kind` relative to each index variable; `height`; hash-cons id | per function | SQT skeleton, `SqDef` table, `ExprDag` view |
| B | **Match** | For each sequence-region node: Sequence Tree PHF on the canonical definition text -> regex fusion -> structural -> named -> hand-off candidates (6.1) | per function, per height level (wavefront) | `rule`, `class_sym`, `match_source` |
| C | **Domain / Analyse** | Order, coefficient class, characteristic polynomial and exact roots, term class (`G`, `H`, `P`, `R`), index domain and its exception list, integer width and overflow horizon, growth class, state-space finiteness (7.2, 7.6, 7.12, 7.15) | per definition (exact arithmetic + peer hand-offs) | `SqDomain`, `SqDef`, growth hints |
| D | **Plan** | Ladders R / L / S / T / C / F with cost model and budgets (7, 9); reduced sub-requests; hand-offs | per request (tasks) | `SeqPlan` skeleton (unverified) |
| E | **Verify** | Stamp every result (8.4): induction certificate, exact first-`N`-terms check against the *definition*, rigorous enclosure, proof of non-existence | per result | stamped `SeqResult`s |
| F | **Emit** | Instantiate rule programs through `SequenceEmitter` / `RecurrenceSolver` into VIR / bytecode / kernels (13) | per function/target | code objects |

Stages E and F never publish an `Unverified` result unless `SqtConfig.allow_unverified = 1`; such results are flagged and excluded from exactness audits and from the shared L1 memo cache.

## 4.2 Stage A — iterative post-order traversal and canonicalization

```
visit(root_fn_body):
    stack <- [(root, state=Enter)]
    while stack not empty:
        (n, st) <- pop
        if st == Enter:
            push (n, Exit); push children of n in reverse order as Enter
        else:                                     # Exit: all children classified
            classify(n)                           # node_kind (per active index set), hash-cons id, height = 1 + max(child heights)
            if defines_sequence(n): open_def(n)   # 4.4: recursion, state-update loop, generator, accumulation, explicit f(n)
            if is_request(n): open_request(n)     # records def, index var, domain, wish, policy; marks its sub-DAG as region
```

- **No recursion** (deep generated expressions cannot overflow the stack); work is `O(nodes)`.
- **Hash-consing**: `hc_id(n) = intern(kind, op, [hc_id(children)], const_payload)`: the basis for CSE, for the plan cache (9.3) and for the **equality marker** `=` of the flat grammar (6.3).
- **Canonicalization before hashing** (so the PHF key matches the catalog's key32, the FNV-1a of the whitespace-free expression text, which the container reproduces; *computed*: 0 mismatches over the 1255 leaves): subscript forms `a_(n-1)`, `a[n-1]`, `a(n-1)`, `f(n - 1)` -> one **shift reference** `seq(a, shift = -1)`; the forward form `a_(n+1) = g(a_n)` is rewritten to the backward form `a_n = g(a_(n-1))` with the index shifted (the catalog uses both: `a_(n+1) = 1/(1 + a_n)` and `a_n = 5*a_(n-1) - 6*a_(n-2)`); base cases written as `$if n < 2 { $ret n }` become initial values `a_0 = 0, a_1 = 1` in index order; `e**y -> exp(y)`, `sqrt(y) -> y**(1/2)`, `(-1)**n -> alt(n)` (a distinct sign head), `C(n, k)`, `n!`, `(a)_n`, `F_n` (named sequences) -> normal forms for the hypergeometric-term detector (class `H`); associative-commutative operands are sorted by hash-cons id. Both the catalog and the program text pass through the same canonicalizer, so `T(n) = 2*T(n/2) + n` and `T(n) = n + T(n // 2) * 2` are one key.
- **SSA versioning**: assignments re-bind names; Stage A renames each target to a fresh version `x#k`. A loop-carried variable is a **state variable** `s#loop` with an initial version and a next version; the state vector of a loop is the tuple of its carried variables.
- **Index sets**: a request names its index variable `n` (or `{n, k}` for a triangle `S(n, k)`, `C(n, k)`). A node is `Index` if it depends on `n` only, `SeqRef` if it reads the sequence at a shifted index, `Parameter` if it depends only on other varying symbols (a `$param` field, a symbolic coefficient), `Constant` otherwise. A node depending on both `n` and a parameter (`p*a_(n-1)`) is `SeqRef` with the `HasParam` flag; the region stage computes the case split on the parameters (the discriminant of `chi`, 7.2).

## 4.3 Statements and assignments

| Source form | SQT handling |
| :--- | :--- |
| `y <- f(n);`, `y = ...;`, `e -> y;`, chained `a <- b <- e;` | one definition `y#k := request`; the plan result is bound to `y#k`; later uses are `Constant` (or an operand of a composite request) |
| `(a, b) <-- (term(n), partial(n))`, `-->` | arity-checked parallel definitions; independent tasks sharing CSE and the definition arena |
| nested group `<---`, `--->` | flattened to the same parallel set |
| `(a, b) <- (b, a + b)` inside a loop | a **state update**: the carried tuple is a `System` definition of order 2 (affine map: matrix power, 7.3) |
| compound assignment `s += term(n)` inside a loop | **accumulation**: a `PartialSum` request over the loop index (4.4); outside a loop it is plain arithmetic |
| `+++` cumulative sum | a `PartialSum` request, planned with the upper limit symbolic (`sum_(k=1..n) k**2 -> n(n+1)(2n+1)/6` is a closed-form *function of n*, not a loop) |
| `++ / --` | `Arithmetic` |
| assignment into a place (`a[i] <- f(i)`) | the request is hoisted; the place update is a plain store; a table filled by `a[i] <- a[i-1] + a[i-2]` is a **tabulated recurrence** (definition detected from the loop, 4.4) |
| `$const` / `$comptime` target | the request is evaluated at compile time with exact arithmetic when its inputs are constants; the value is folded only when the stamp is `Certified`, `Certificate`, `TermsChecked` over the whole requested range, or `Tabulated` |

## 4.4 Control flow and detection of sequence definitions

**Detection rules** (Stage A, every one is verified structurally; a failed detection leaves the code untouched):

| Construct | Detected as | Conditions (all checked) |
| :--- | :--- | :--- |
| **Recursive function** `$fn f(i64 n) -> i64` whose body returns an expression in `f(n - c_1) ... f(n - c_k)`, `n` and constants, guarded by `$if n < k` / `$if n == c` base cases | `Recurrence` of order `k = max c_i` (`f(n - 2) + f(n - 1)`: Fibonacci) | purity (no I/O, no mutation of shared state), integer-typed parameter, `c_i` literal positive constants, base cases cover every index `0 .. k - 1` (else the function is partial on `n < k`: domain exception recorded), no other call path into `f` |
| Recursion with a **division** `f(n / b)`, `f(n // b)`, `f(n >> s)`, `f((n + 1) / 2)`, `f(floor(n / b)) + f(ceil(n / b))` | `DivideConquer` (7.5) | `b` a literal integer `>= 2`, a non-recursive combine term `g(n)`, base case at `n <= n_b` |
| **Mutual recursion** `f`, `g` calling each other at shifts | `System` of order (sum of orders), the SCC of the call graph | same purity and base-case conditions for every member |
| **Two-index recursion** `C(n, k) = C(n-1, k-1) + C(n-1, k)`, Stirling, Eulerian, Delannoy | bivariate `Recurrence` (a *triangle*) | closed forms and GF come from catalog rows (P07, P11), else `RecurrenceOnly` with an exact memoized DP kernel (`O(n k)`), never a guess |
| **State-update loop** `$for i in 0..n { (a, b) <- (b, a + b); }` or `$for ... { x <- g(x); }` | `System` / `IteratedMap` with the loop count as the index; `a_n = a` after `n` iterations | counted loop, pure body, the carried variables read only by the update, the loop bound not modified in the body |
| **Accumulation** `s += term(i)`, `s = s*r + t(i)`, `s = s * factor(i)` in a counted `$for i in lo..hi` | `PartialSum` / `Product` / first-order linear recurrence `s_i = r s_(i-1) + t(i)` | pure body, `term` depends on `i` and loop invariants only, the accumulator read only by its own update; **floating-point** accumulators are *never replaced* (their rounding is part of the loop's meaning) unless the type is integer, bigint or rational, or the request itself states a tolerance policy (`ByTolerance`) |
| **Fixed-point loop** `$while |x_new - x| > tol { x <- g(x); }` | `IteratedMap` request `Limit` + `ConvOrder`; the loop is **kept** (its stopping rule is data dependent); the plan supplies the fixed point, basin, order and the *number of iterations bound* for a given `tol` | `g` pure; contraction or monotone invariant established (7.7) |
| **Generator** `$yld` yielding `a_0, a_1, ...` from a loop state | the same `System` over the state; `take(n)` / `nth(g, n)` become `Term` requests; a generator yielding partial sums is a `PartialSum` request | state carried in locals, no external effects between resumes |
| **EMA / momentum / running mean** `m <- beta*m + (1 - beta)*x_t`, `v <- v + x_t` with constant `beta` | linear first-order recurrence with forcing; closed form `m_t = beta**t m_0 + (1 - beta) sum beta**(t-k) x_k`; **bias correction** `1/(1 - beta**t)` recognized (catalog rows `Adam bias-correction`, P16.C02) | `beta` constant or `$param`; the closed form is used for analysis (limit, rate, bias), the loop for the data-dependent `x_t` |
| `$if / $elif / $else`, ternary **on the index** (`n % 2 == 0`, `n < 5`, `n & 1`) | `Piecewise` definition: one plan per residue class / threshold piece (`Residue` domains) | predicate over `n` only (affine congruence, comparison, bit test); otherwise the node is `Arithmetic` |
| `$if` around a request | planned once per branch; both plans cached; the runtime picks one | — |
| `$switch` / `$match` on the index | arm-wise split as `$if`; arms with unreachable guards dropped | — |
| `$while` with data-dependent exit / non-counted loops | **not** a sequence request (a sequence of unknown length); the *map* may be an `IteratedMap` request | — |
| `$break` / `$continue` / early `$ret` in a loop | desugared; an accumulation loop with an early `$break` is not a sum request (its length is data dependent) | — |
| `$try / $catch / $finally`, `$defer` | `SqError` values (section 16) are ordinary results; a failing request raises at the call site, never at plan time unless `strict` | — |
| `$await` / `$async` calls | the awaited value is a normal value; the request may itself be an `$async` hand-off task | — |
| `$stmac` step, `$pl` / `$ppl` stage | stage composition = function composition; no sequence definition crosses a state transition; a recurrence inside a stage is planned with the stage's own SQT | — |

**Strength reduction.** A detected recursive definition whose plan has a verified closed form or an `O(log n)` kernel (fast doubling, matrix power) is **replaced** at its call sites by the plan's kernel, guarded by: the domain `n >= n0` (negative `n` keeps the original behaviour, including its error), the overflow horizon `N_fit` of the declared integer type (7.15: for `n > N_fit` the guard falls through to the original code, which traps or wraps exactly as the source specifies), and the `Exact` policy for the numeric type. The original function stays available as the guarded fallback and as the verification oracle (8.4).

## 4.5 Calls, functions, classes

**Calls.** For a call whose callee is a sequence term `y <- F(n)`:
1. *Intrinsic / library function* with a catalog leaf (`fibonacci`, `lucas`, `catalan`, `bell`, `partitions`, `stirling2`, `totient`, `mobius`, `sigma`, `H_n`, `Gamma`-based `C(n, k)`) -> matched by section 6 (`PhfExact` or `NamedClass`), with closed form, generating function, asymptotics, period and `N_fit` from the row and from the derivative registry (10.9).
2. *User function*: a body that is a single pure expression within `inline_budget` is **inlined symbolically**; a recursive body is detected by 4.4; a body with control flow on the index becomes `Piecewise`; a body with loops/mutation/foreign calls becomes `Opaque`, **except** a body detected as a recurrence, state update or accumulation (4.4).
3. *Recursive function (SCC)* -> never expanded symbolically (no finite expression) unless it matches 4.4; otherwise `ExactEval` (7.5, rung R10) with the call as the evaluated kernel; summaries reach a fixed point on `depends_on_param` (monotone).
4. *Foreign (`$translate`) or unresolved callee* -> `Opaque`: require `@seq_rule` (**PENDING CONVENTION** spelling, as `@stop_grad` in the GST), else the exact-evaluation rung flagged `Exact`, else error `E16041`.

**Classes (`$cls`).** `$param[...]` fields (and `$pbuf`, `$preg`, ...) read by a recurrence body or an initial value are **`Parameter`** nodes: coefficients are symbolic in them and the plan carries a **case split on the parameters** (`a_n = p a_(n-1) + q a_(n-2)`: the discriminant `p**2 + 4 q` selects real distinct, repeated, or complex roots, 7.2): the plan stores the cases and their guards, never a closed form valid for one `(p, q)`. Each `$mtd` gets its own SQT/summary keyed by `(impl, method, instantiation)`. A `ClassSeqSummary` unions the definitions of all methods. Virtual dispatch uses the concrete summary when devirtualized; otherwise the call site uses the conservative union of the overriding methods' `depends_on_param`. Non-parametric fields are `Constant`.

## 4.6 Equations and implicit constructs

| Construct | SQT handling | Catalog leaves used |
| :--- | :--- | :--- |
| Implicit sequence `x_n` = the unique root of `G(n, x) = 0` in a bracket (`x**n + x = 1`, the n-th prime) | dominant-balance / monotone-bracket asymptotics (rung R9, 7.5); existence and uniqueness by the intermediate value theorem on a proved bracket; **no closed form is invented**; limit by monotone-bounded or squeeze (L4, L10) | P04.C01 implicit rows, leaf 890 |
| Property-defined sequence (n-th prime, popcount parity, `phi(n)`, `sigma(n)`) | `Arithmetic` terms: named lookup, DGF (7.3), asymptotic by the table (`pi(x) ~ x/ln x`, PNT leaf 42), automatic-sequence detection (7.12) | P02.C02, P07.C01 (arithmetic functions group, 42 rows) |
| Subsequence `a_(n_k)`, tail, shift, `a_(2n)`, `a_(n!)` | `Subsequence` definition: composition with an increasing index map (8.1); limit equals the limit of the sequence if it exists; cluster sets by residue classes (7.9) | P04.C01 (leaves 83-112) |
| Sequence of sets / distributions / functions | `FunctionSeq` (7.13) | P13 |
| Recurrence with floors/ceilings `T(floor(n/2)) + T(ceil(n/2))` | `DivideConquer` with the discrete-interval Akra-Bazzi form (leaf 687, 696) | P09.C01 |
| Random recursion (quicksort average `T(n) = n - 1 + (2/n) sum T(k)`) | full-history recurrence: subtraction trick `n T(n) - (n - 1) T(n - 1)` gives a first-order form (7.4), closed form with `H_n` | P09.C01 (leaf 697) |

---

# 5. COVERAGE: EVERY CONSTRUCT CLASS & EVERY CATALOG CHAPTER

## 5.1 Expression constructs

| AST expression class | Role in the SQT | `node_kind` | Rule source |
| :--- | :--- | :--- | :--- |
| literal, `$const`, `$comptime` value | constant coefficient / factor | `Constant` | none |
| identifier equal to the index variable | the index `N` | `Index` | none (class `N`) |
| `f(n - k)`, `a[n - k]`, `a_(n-k)`, `f(n / b)` | shift reference `Xk` / `Xh<b>` | `SeqRef` | 6.3 |
| other identifier / `self.W` field | constant, or `Parameter` if it varies | `Constant` / `Parameter` | none |
| `a + b`, `a - b`, `-a`, `c * a` | linear combination of terms; keeps linearity classes (`Lc`, `Lp`) | by operands | linearity of recurrences (leaf 609, 821) |
| `a * b` | product of terms: class `G`, `H`, `P` closed under product; nonlinear if both are `SeqRef` | by operands | 7.4, leaves 642-643 |
| `a / b` | rational term; quotient of `SeqRef` is the Mobius form (7.5) | by operands | leaf 235 |
| `a ** b` | `n**s` (p-class), `c**n` (geometric class `G`), `x**n` in a function sequence | by operands | rows P04.C03 |
| `n!`, `C(n, k)`, `(a)_n`, `gamma(n + c)` | hypergeometric term, class `H`; Gamma-extension available for `RealExt` | `RealExt` / `Index` | rows P05, P07 |
| `a // b`, `a % b`, bit/shift/compare/logical, `floor`, `ceil`, `popcount`, `gcd` | `Arithmetic` (never extended to real `x`); piecewise by residue class when `b` is a literal | `Arithmetic` / `PiecewiseQ` | 7.12 |
| `abs`, `sign`, `max`, `min`, ternary, `$match` on the index | piecewise per residue class / threshold | `PiecewiseQ` | 4.4 |
| `f(args)`, `obj.m(args)` | library function or user callee | by callee | 4.5, section 6 |
| `x \|> f \|> g` | composition `g(f(n))`: iterated map when `f = g` repeated | by operands | rows P09.C02 |
| `sum(...)`, `prod(...)`, `$eval("sum_(k=1..n) ...")`, catalog text | a `PartialSum` / `Product` request (or an operand) | request | 6.6, 6.7 |
| `limit(...)`, `integrate(...)`, `series(...)` as an operand | opaque operand until the peer plan arrives (`$handle`) | by value | 10 |
| `A @ B`, `$einsum`, `$eigval`, matrix power `A**n` | matrix-valued sequence `v_n = A**n v_0` (7.3); `$eigval` feeds the dominant-root rung | `RealExt` (matrix-valued) | leaves 38, 620-622 |
| `(a, b, c)` tuple | vector-valued state (componentwise or `System`) | by operands | 4.4 |
| random draw (`rand`, `normal`, `sample`) | `Random`: only `Stochastic` requests | `Random` | P14 |
| `$await h`, async call | value passes through | by value | 4.4 |
| class construction | constants | `Constant` | 4.5 |

## 5.2 Statement constructs

All members of the statement classification of the GST (`VarDecl`, the six assignment forms, `If`, `Switch`, `Match`, all loops, `Break`, `Continue`, `Ret`, `Yld`, `Defer`, `Try`, `Jump`, `Block`, `StmacStep`, `PlStage`, `PplStage`, `Await`, `Spawn`, `Eval`, `Exec`) are handled as described in 4.3-4.5: the SQT adds no statement kinds, it only recognizes **where a sequence is defined or requested** (including state-update loops, accumulation loops and recursive functions) and what it depends on. `$jump` regions are not hoisted (the request stays in place, planned independently).

## 5.3 Expression *sources* the traversal accepts

| Source | Path |
| :--- | :--- |
| Compiled function / method body | typed AST (phase 5.11) |
| Tier-1 bytecode of an already-compiled function | bytecode -> expression DAG reconstruction (register SSA is single-assignment); loop-carried registers give the state vector |
| `$eval("...")` / `$exec("...")` text | regex lexer -> Pratt parser -> AST -> same pipeline (6.6) |
| Sequence strings in the catalog dialect (`a_n = 5*a_(n-1) - 6*a_(n-2), a_0 = 1, a_1 = 4`, `T(n) = 2*T(n/2) + n`) | regex lexer path; the trailing `, a_0 = ...` clauses are parsed as initial values, a trailing `(n >= 1)` as a domain annotation (6.6) |
| Foreign snippets (`$translate: true`) | translated to VIR first; the SQT runs on the VIR-level expression DAG; failures -> `Opaque` |
| `$flowchart` / `.mmd` executable graphs | lowered to AST by the flowchart engine first |

## 5.4 Catalog binding: every chapter of `sequences.md` / the Sequence Tree

*Computed*: classification of the 1255 catalog leaves (773 table rows + 482 rule lines) by chapter, group and the text of the entry (heuristic, applied by the generator; groups named in the catalog give the row classes `expl`, `recd`, `fpow`, `fgeo`, `ftel`, `fbin`, `ffib`, `fhar`, `ftrg`, `szeta`, `sgeo`, `sbin`, `seul`, `sfou`, `spi`, `clrs`, `ccmb`, `cnth`, `fpw`, `fun`, `flp`, `rw`, `mc`, `mg`, `erg`, and chapters without groups give `clsm`, `comb`, `dyn`, `lrs`, `dcr`, `acx`, `dif`, `asx`, `qid`, `mlx`).

- **rule classes** (482): `rconv` 82 (P01.C01 + P04.C02: convergence theorems and tests), `rdef` 30 (definitions: tails, subsequences, sequence spaces), `rrec` 45 (P02.C01 + P08.C01: linear recurrences, GF, Z, P-recursive), `rdc` 21 (divide-and-conquer), `rfix` 40 (fixed points, iterations, continued fractions, chaos), `racc` 39 (transformations and acceleration), `rdif` 26 (difference calculus), `rasy` 25 (asymptotic methods), `rfun` 45 (sequences of functions), `rsto` 53 (stochastic), `rq` 22 (q-sequences), `rml` 54 (machine learning). They are structural combinators and theorems invoked by the ladders (`Structural`, never by shape); the rules that state a **theorem with hypotheses** (Stolz-Cesaro, monotone convergence, Banach, Poincare-Perron, Tauberian, Akra-Bazzi, Skolem-Mahler-Lech) additionally provide the **guard predicates** of 7.6-7.12 (the hypothesis text is compiled into a guard, never trusted as satisfied): *computed*, 70 rules state an equivalence (`<=>`/`iff`) and 50 state an explicit condition keyword (`if`, `when`, `provided`, `under`; the two counts overlap).
- **row classes** (773, 35 classes): `expl` 54 + `recd` 34 (limits table P04.C03), `fpow` 21, `fgeo` 14, `ftel` 16, `fbin` 21, `ffib` 10, `fhar` 8, `ftrg` 13 (finite sums P05), `szeta` 39, `sgeo` 33, `sbin` 19, `seul` 8, `sfou` 12, `spi` 18 (infinite series P06), `clrs` 41, `ccmb` 30, `cnth` 42 (classical sequences P07), `lrs` 35 (solved recurrences), `dcr` 26, `acx` 11, `dif` 26, `asx` 42, `fpw` 14, `fun` 21, `flp` 9, `rw` 13, `mc` 11, `mg` 7, `erg` 11, `qid` 33, `mlx` 24, `clsm` 18, `comb` 22, `dyn` 17.
- Rows split by shape (*computed*, heuristic): **403 flat-matchable** (the expression text is a mathematical expression or a recurrence definition: reached by PHF/regex) and **370 name/description-shaped** (`Fibonacci F_n (F_0=0, ...)`, `Look-and-Say sequence`: reached by `name-*` patterns and the binding table of 6.7); of the 482 rules 480 are name-shaped (`Name: statement`) and are dispatched structurally by request head and operator kind. **141 rows carry an explicit initial-term list** (`terms (n = 0, 1, ...): 1, 4, 14, 46, ...`, in P07.C01 111, P08.C02 29, P15.C02 1): they become **verification oracles** (8.4) for the plans that reproduce their sequence. 58 leaves state an explicit index-domain annotation (`n >= 1`, `(n >= 0)`), which becomes the leaf's `DomainGuard` and the default `SqDomain` of an instantiated result. *Computed*: 89 rows are written as recurrence definitions (`a_n = ...`, `T(n) = ...`, `x_(n+1) = ...`), 90 rows state an asymptotic `~`, 61 an OGF, 15 an EGF, 10 a DGF.

Reached by **automatic matching**: 403 flat-matchable rows plus 482 structural rules; reached by **name/binding**: 370 rows. Nothing is reached "by guessing".

| branch | chapter | leaves | rule | row | flat | name | terms | classes | how the SQT reaches them |
|:---|:---|---:|---:|---:|---:|---:|---:|:---|:---|
| P01.C01 | Core Sequence & Convergence Rules | 19 | 19 | 0 | 0 | 0 | 0 | rconv 19 | ladder L structural: monotone, squeeze, Stolz-Cesaro, Cesaro, tests, Banach (`Structural`, guard predicates of 7.6) |
| P01.C02 | Sequences & Series Table | 18 | 0 | 18 | 5 | 13 | 0 | clsm 18 | ladders R/S/L table lookup (`PhfExact` + `NamedClass`): progressions, power sums, standard limits, Stirling |
| P02.C01 | Recurrence & Number-Theoretic Rules | 7 | 7 | 0 | 0 | 0 | 0 | rrec 7 | rungs R2, R3, R4 and the GF kinds (`Structural`): linear recurrence, matrix power, OGF/EGF/DGF, PNT, Weyl |
| P02.C02 | Combinatorial & Number-Theoretic Sequences Table | 22 | 0 | 22 | 1 | 21 | 0 | comb 22 | binding table (6.7) by name; closed forms and asymptotics as R1 rows |
| P03.C01 | Orthogonal, Numerical, Dynamical & Stochastic Sequences Table | 17 | 0 | 17 | 0 | 17 | 0 | dyn 17 | ladders T/L/F rows by name: three-term families, convergents, Newton/secant/Halley, Aitken, logistic |
| P04.C01 | Definitions and Types of Sequences | 30 | 30 | 0 | 0 | 0 | 0 | rdef 30 | definition detection (4.4) and domain/subsequence semantics (`Structural`, never matched by shape) |
| P04.C02 | Convergence Criteria and Theorems for Sequences | 63 | 63 | 0 | 0 | 0 | 0 | rconv 63 | ladder L tests and theorems; guard predicates; Stolz-Cesaro, Cauchy, Bolzano-Weierstrass, tails (`Structural`) |
| P04.C03 | Limits of Sequences Table (Explicit, Recursive, and Classical) | 88 | 0 | 88 | 82 | 6 | 0 | expl 54, recd 34 | ladder L1 table (`PhfExact` + `RegexFusion`): 82 flat limit rows; recursive limits via L7 |
| P05.C01 | Finite Sums Table | 103 | 0 | 103 | 96 | 7 | 0 | fpow 21, fgeo 14, ftel 16, fbin 21, ffib 10, fhar 8, ftrg 13 | ladder S1 table (`PhfExact`): Faulhaber, geometric, telescoping, binomial, Fibonacci, harmonic, trigonometric sums |
| P06.C01 | Infinite Series Table | 129 | 0 | 129 | 119 | 10 | 0 | szeta 39, sgeo 33, sbin 19, seul 8, sfou 12, spi 18 | ladder S1 named infinite sums (the sum itself is an SST ladder-Y request, 10.4): zeta, geometric, Euler, Fourier, pi/e/ln |
| P07.C01 | Classical Sequences Table | 113 | 0 | 113 | 1 | 112 | 111 | clrs 41, ccmb 30, cnth 42 | ladder R1 named sequences by `name-*` + binding table (112 of 113 name-shaped): closed form, OGF/EGF/DGF, asymptotics, initial terms |
| P08.C01 | Linear Recurrence Theory | 38 | 38 | 0 | 0 | 0 | 0 | rrec 38 | ladder R theory: R2 characteristic roots, R3 GF/Z, R4 matrix, R6 P-recursive, Poincare-Perron, Berlekamp-Massey, mod m (`Structural`) |
| P08.C02 | Solved Linear Recurrences Table | 35 | 0 | 35 | 24 | 11 | 29 | lrs 35 | ladder R1 solved recurrences (24 flat by definition text, 11 by name): oracle rows with initial-term lists |
| P09.C01 | Divide-and-Conquer and Nonlinear Recurrence Rules | 21 | 21 | 0 | 0 | 0 | 0 | rdc 21 | rung R7 divide-and-conquer: Master theorem, Akra-Bazzi, unrolling, floors/ceilings (`Structural`) |
| P09.C02 | Fixed Points, Stability, and Iteration Rules | 40 | 40 | 0 | 0 | 0 | 0 | rfix 40 | rungs L7 / R8 fixed points, stability, Newton, Halley, secant, AGM, continued fractions, chaos (`Structural`) |
| P09.C03 | Divide-and-Conquer and Iteration Examples Table | 26 | 0 | 26 | 26 | 0 | 0 | dcr 26 | rung R7 rows by definition text (26 flat): Theta bounds with the Akra-Bazzi exponent |
| P10.C01 | Sequence Transformation and Acceleration Rules | 39 | 39 | 0 | 0 | 0 | 0 | racc 39 | ladder T: Aitken, Shanks, Wynn, Richardson, Euler, Levin, CVZ, summability, Tauberian (`Structural`, validity table 7.11) |
| P10.C02 | Convergence Acceleration Examples Table | 11 | 0 | 11 | 1 | 10 | 0 | acx 11 | ladder T rows by name: numerical oracle rows for the transformations |
| P11.C01 | Difference Calculus Rules | 26 | 26 | 0 | 0 | 0 | 0 | rdif 26 | ladders S / R: difference operators, antidifference, Abel, Zeilberger, WZ, binomial transform (`Structural`) |
| P11.C02 | Difference Calculus Identities Table | 26 | 0 | 26 | 0 | 26 | 0 | dif 26 | ladders S/R rows by name: Newton series, Leibniz rules, falling/rising factorial identities |
| P12.C01 | Asymptotic Methods for Sequences | 25 | 25 | 0 | 0 | 0 | 0 | rasy 25 | ladder L asymptotics: Euler-Maclaurin, Laplace, saddle, Darboux, Flajolet-Odlyzko, Meinardus, Poisson (`Structural`) |
| P12.C02 | Asymptotic Expansions Table | 42 | 0 | 42 | 5 | 37 | 0 | asx 42 | ladder L1 asymptotic table by name + `~` text patterns (37 name-shaped, 5 flat) |
| P13.C01 | Sequences of Functions: Modes of Convergence and Theorems | 45 | 45 | 0 | 0 | 0 | 0 | rfun 45 | ladder F: modes of convergence, Dini, Arzela-Ascoli, M-test, interchange theorems (`Structural`) |
| P13.C02 | Sequences of Functions Examples Table | 44 | 0 | 44 | 36 | 8 | 0 | fpw 14, fun 21, flp 9 | ladder F rows: pointwise-not-uniform, uniform, `L**p` examples (36 flat by `f_n(x) = ...` text) |
| P14.C01 | Stochastic Sequence Rules | 53 | 53 | 0 | 0 | 0 | 0 | rsto 53 | ladder F stochastic: Markov, martingale, ergodic, Robbins-Monro, Galton-Watson (`Structural`) |
| P14.C02 | Stochastic Sequences Table | 42 | 0 | 42 | 5 | 37 | 0 | rw 13, mc 11, mg 7, erg 11 | ladder F rows by name: random walks, Markov chains, martingales, ergodic averages |
| P15.C01 | q-Sequence Definitions | 22 | 22 | 0 | 0 | 0 | 0 | rq 22 | q-analogue definitions, `(a; q)_n`, Gaussian binomials, theta/modular links (`Structural`) |
| P15.C02 | q-Sequence Identities Table | 33 | 0 | 33 | 1 | 32 | 1 | qid 33 | q rows by name (32 name-shaped): q-binomial theorem, Heine, pentagonal recurrence |
| P16.C01 | Machine-Learning Sequence Rules | 54 | 54 | 0 | 0 | 0 | 0 | rml 54 | ladders R/T/L ML schedules and recursions: EMA, momentum, Adam, Robbins-Monro, discounting (`Structural` + loop recognition 4.4) |
| P16.C02 | Machine-Learning Sequences Table | 24 | 0 | 24 | 1 | 23 | 0 | mlx 24 | ladder R1 rows by name: schedules, bias correction, value-iteration contraction |
| **total** | 30 chapters in 16 parts | **1255** | **482** | **773** | **403** | **370** | **141** | | |

The `terms` column counts rows with an explicit initial-term list (verification oracles, 8.4). The rule/row columns reproduce the container's chapter counts exactly (16 parts, 30 chapters, 49 groups).

---

# 6. THE MATCHING ENGINE (SEQUENCE TREE + `$std::regex`)

## 6.1 Match ladder per node (cheapest first)

| Step | Test | Cost | Result |
| :-: | :--- | :--- | :--- |
| 1 | `node_kind` is `Constant` / `Arithmetic` outside a recognized family | `O(1)` | no match needed (constant: a degree-0 sequence; arithmetic: only the `NamedLookup` / period path) |
| 2 | **Sequence Tree PHF** on the canonical key32 of the *definition text* (expression plus initial values, e.g. `a_n=5*a_(n-1)-6*a_(n-2),a_0=1,a_1=4`) (container section 7), then canonical-hash verification (constants bound as *parameters* of the leaf, not compared by value) | `O(1)`, <= 2 probes | `PhfExact` |
| 3 | Node head is in the **fusion-trigger set** -> regex fusion transition (6.4), verified structurally (order, coefficient constancy, equality marker, base cases) | one `RegexSet.matches` on a short line | `RegexFusion` |
| 4 | Class/factory reference or description-shaped name (`fibonacci(n)`, `Look-and-Say`) -> `lookup_name` (370 name-shaped rows) | `O(L)` cold | `NamedClass` |
| 5 | Structural combinator by request kind / operator kind (recurrence class, limit theorem, summation, acceleration, period) | `O(1)` | `Structural` |
| 6 | `@seq_rule` binding | `O(1)` | `UserRule` |
| 7 | Hand-off candidate (rational GF -> partial fractions; coefficient asymptotics -> residue/series; Pade -> functional-approx; transform pair -> Z engine) | `O(1)` decision + async task | `Handoff` |
| 8 | Exact-evaluation rung (7.5, R10) | `O(terms)` bigint | `Exact` (flagged) |
| 9 | none of the above and exact evaluation disabled | — | error `E16041` |

Most nodes finish at step 1 or 2. **The regex engine runs only on nodes whose head can root a fusion/family/text pattern**, so its cost is proportional to the number of such nodes, not to the AST size.

## 6.2 Why a flat regex is sound for tree matching

Identical argument to the GST (section 6.2 there): regular tree languages = bottom-up tree automata. Nodes are processed in post-order, each child already reduced to a **class symbol**, and a parent is matched by a regex over the **flat line** `head/arity child_class...`. The entire automaton is one `RegexSet` (linear FSA, no look-around, no back-references, no counted repetition in default mode; [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)). Consequences:

- Composite recognition (`2*T(n/2) + n`, `x_n - f(x_n)/f'(x_n)`, `x - (y - x)**2/(z - 2y + x)`) is a **chain of small transitions**, each verified.
- **No back-references**: equality of two operands uses the **equality marker `=`**, and *non-regular* conditions specific to sequences (the coefficients of a linear combination being constants, the shifts being literal and distinct, a polynomial coefficient having bounded degree, the ratio `t(n+1)/t(n)` being a *rational function of n* for class `H`, base cases covering the order, `b >= 2` in `T(n/b)`, `f'` being the derivative of `f` for the Newton fusion) are checked in the **verify** step, never encoded in the regex.
- **Untrusted text is safe**: no catastrophic backtracking; `BACKTRACK_BOUNDED` is never enabled by the SQT.

## 6.3 The flat-line grammar (ASCII, one line per node)

```
line        := head "/" arity { " " child } "\n"
head        := op-name | "call:" qualified-name | "sum" | "prod" | "idx" | "cast:" type | "sel" | "alt" | "fact" | "poch" | "binom" | ...
child       := class-sym | "="                       # "=" : this child is hash-cons-equal to the previous child
class-sym   := placeholder | fusion-state | leaf-class
placeholder := "N"        # the index variable (integer-valued)
             | "C"        # constant w.r.t. N and the sequence (any)   | "C0" "C1" "C2" "Chalf" "Cm1"   # value-specialized constants
             | "X1" ... "X8" | "Xk"   # the sequence at shift -1 .. -8 (a_(n-1) ... a_(n-8)); "Xk" = any other literal shift (verified)
             | "Xh2" "Xh3" "Xh"       # the sequence at the divide-and-conquer argument n/2, n/3, n/b
             | "Y0" "Y1" "Y2" "Yk"    # element of an INPUT sequence at forward shift 0, 1, 2, k (transformation windows; not the sequence being defined)
             | "Lc"       # linear combination of shift references with constant coefficients (homogeneous part of a linear recurrence)
             | "Lp"       # linear combination with coefficients polynomial in N (holonomic)
             | "Lr"       # linear combination with coefficients rational in N (first-order r(n) a_(n-1))
             | "Q"        # nonlinear combination of shift references
             | "A"        # affine in N: a*N + b with a a nonzero constant
             | "P"        # polynomial in N (degree >= 2)
             | "R"        # rational function of N
             | "H"        # hypergeometric term in N: t(N+1)/t(N) a rational function of N
             | "G"        # geometric term c * q**N (H with constant ratio)
             | "Z"        # power-type term N**s (p-sequence class), s constant
             | "S"        # alternating sign alt(N) = (-1)**N
             | "Gm"       # gamma/factorial of an affine index expression
             | "T"        # periodic term: function of N mod m (parity, residue classes)
             | "Dn"       # arithmetic function of N (phi, sigma, mu, popcount, floor, gcd)
             | "E"        # real-extendable smooth term (has a real-variable extension f(x))
             | "M"        # matrix / vector valued
             | "U"        # unclassified sequence sub-expression
fusion-state:= "F" ident                              # intermediate state of a fusion chain (e.g. Fnw1, Fait, Fdc)
leaf-class  := "K" digits                             # class of catalog leaf ordinal n (n = Sequence Tree leaf)
```

The class lattice used by verify is `C < A < P < R`, `G < H`, `Z < H`, `T` and `S` multipliers compatible with every term class, `E` above `H`/`R` (all of them have real extensions), `Dn` incomparable with `E` (no real extension), `Lc < Lr < Lp < Q`; `U` is above all (a `U` node can later be proved `H`/`Lc` and re-classified, never the reverse).

Examples (post-order, one node per line):

| Source subexpression | Flat lines (bottom-up) |
| :--- | :--- |
| `a_n = 5*a_(n-1) - 6*a_(n-2)` | `mul/2 C X1` -> `Lc`; `mul/2 C X2` -> `Lc`; `sub/2 Lc Lc` -> `Lc` (order 2, constants 5, -6) -> with `a_0 = 1, a_1 = 4`: **`K(647)`** (solved-recurrence row, `2*3**n - 2**n`) by PHF, else rule **`K(609)`** + R2 |
| `a_n = a_(n-1) + a_(n-1)` | `add/2 X1 =` -> **`Lc`** with the single coefficient 2 (equality marker; geometric ratio 2) |
| `a_n = a_(n-1) + a_(n-2)` | `add/2 X1 X2` -> `Lc` (marker false: order 2, characteristic `x**2 - x - 1`, Fibonacci row 44 + R2) |
| `a_n = (4n - 2)*a_(n-1)/(n + 1)` | `mul/2 C N` -> `A`; `sub/2 A C2` -> `A`; `mul/2 A X1` -> `Lr`; `add/2 N C1` -> `A`; `div/2 Lr A` -> **`Lr`** (first order, hypergeometric) -> **`K(672)`** (Catalan) |
| `T(n) = 2*T(n/2) + n` | `div/2 N C2` -> `Xh2`; `mul/2 C2 Xh2` -> `Fdc`; `add/2 Fdc N` -> **`K(Master Theorem)`** family: `a = 2`, `b = 2`, `f(n) = n` (rules 683-685) |
| `x_n = x_(n-1) - (x_(n-1)**2 - 2)/(2*x_(n-1))` | `pow/2 X1 C2` -> `Q`; `sub/2 Q C2` -> `Fnw1`; `mul/2 C2 X1` -> `Fnw2`; `div/2 Fnw1 Fnw2` -> `Fnw3`; `sub/2 X1 Fnw3` -> **`K(723)`** (Babylonian square root, fused Newton) |
| `s[n] - (s[n+1] - s[n])**2/(s[n+2] - 2*s[n+1] + s[n])` | `sub/2 Y1 Y0` -> `Fait`; `pow/2 Fait C2` -> `Fait2`; the denominator chain -> `Faitd`; `div/2 Fait2 Faitd`; `sub/2 Y0 Fait3` -> **`K(770)`** (Aitken process written by hand) |
| `sum_(k=1..n) k**2` | `pow/2 N C2` -> `P`; `sum/3 N C1 N P` -> **`K(square sum)`** (`n(n+1)(2n+1)/6`) |
| `1/(1 + a_(n-1))` | `add/2 C1 X1` -> `Fmo`; `div/2 C1 Fmo` -> **`Q`-Mobius** (linear fractional: matrix form, 7.5; leaf 235) |
| `n % 2 == 0 ? a_(n-1) + 1 : 3*a_(n-1) + 1` | `T` guard on parity, two affine branches -> `Piecewise` (Collatz-type map, leaf 740; period / cycle ladder C) |

## 6.4 Compiling the rule automaton (`SqtRuleAutomaton`)

At build time the Sequence Tree catalog (and the built-in fusion table) is compiled into flat transition patterns:

```
transition := (id, pattern_regex, from_classes, to_class, leaf_or_state, priority, verify_kind)
```

- **Pattern regex** is anchored (`^...$`), ASCII, `RegexFlags::ASCII_ONLY | MULTILINE`. A child position accepts a *set* of class symbols (e.g. `[AP]`); `U` accepts any sequence class.
- **Pattern generation from catalog text**: catalog expressions use `a_n`, `F_n`, `T(n)`, `x_n`, `s_n` for the sequence, `n`, `k` for indices, `a, b, c, p, q, r, s, d` for constants (`a_n = 5*a_(n-1) - 6*a_(n-2), a_0 = 1, a_1 = 4`, `sum_(k=1..n) k**p`); the generator tokenizes the expression, maps constants to `C`, the index to `N`, shift subscripts to `X<k>`, `n/b` arguments to `Xh<b>`, and moves each initial-value clause and each `n >= n0` annotation into a **`DomainGuard`** attached to the leaf; the guard is not part of the regex. Rows whose initial values are specific (`a_0 = 1, a_1 = 4`) produce an *exact* leaf (PHF on the full definition text) **and** a *family* pattern for the recurrence shape with the initial values abstracted, so a changed initial value still reaches the family rule and the ladder.
- **Priority** = number of non-placeholder tokens (more specific wins); ties by catalog order (deterministic). A leaf with specific constants loses to the family leaf only when the constants differ (the specific row is an exact PHF hit first).
- **Verify** (`verify_kind`): after a regex candidate, an exact structural check runs against the hash-consed node: arity, constant values for `C<v>`, equality-marker truth, **coefficient constancy** (every coefficient of a `Lc` is free of `n` and of the sequence), **shift distinctness and literalness**, the **hypergeometric-term test** (ratio `t(n+1)/t(n)` reduced to a rational function in `n`: exact, over `Q(params)`), `b >= 2` for `Xh<b>`, `f'` equal to the symbolic derivative of `f` (derivative GST hash-cons equality) for Newton fusions, base-case coverage of the order, the leaf's `DomainGuard`. A regex hit alone never decides a match.
- **Set size** *computed*: 403 flat-matchable rows against `RegexLimits.max_set_patterns = 4096` -> `ceil(403 / 4096) = 1` shard, partitioned (if the limit is lowered) by definition kind (explicit, recurrence, divide-and-conquer, iteration, sum); the hot set holds only the fusion-trigger transitions (target: tens to low hundreds of patterns). The 370 name/description-shaped rows have only a name pattern in the `name-*` shard; the 482 rules are dispatched structurally.
- **Compile once, share**: `regex_compile` is `ASYNC`; the immutable program is published with one release store and keyed by the Sequence Tree SHA-256 (`c08d5a7e...`, section 19).

### Built-in fusion families (each target is a catalog leaf or rule)

| Fusion | Prefix-form pattern (child classes abstracted) | Fused leaf / rule (catalog leaf ordinal) | Verify |
| :--- | :--- | :--- | :--- |
| Constant-coefficient linear recurrence | `add/sub(mul(C, Xi), ...)` over distinct shifts -> `Lc` | rules 37, 609-613; solved rows P08.C02 | coefficients constant; order `<= order_max` |
| First-order affine | `add(mul(C, X1), F)`, `sub(mul(C, X1), C)` | rows 655-657 (`2a + 1`, `3a - 2`, `a + n`); variation of parameters 828-829 | forcing term class (`C`, `P`, `G`, `H`) |
| Doubling / equality | `add(X1, =)`, `mul(X1, =)`, `mul(X1, X1)` | geometric `a_n = 2 a_(n-1)`; squaring `a_n = a_(n-1)**2` (`a_0**(2**n)`) | hash-cons equality |
| Fibonacci-type | `add(X1, X2)` and constant-weighted variants | Fibonacci, Lucas, Pell, Jacobsthal, Tribonacci rows (P07.C01 `clrs` group, 41 rows) | order 2 or 3, constants literal |
| Hypergeometric first order | `mul(Lr-factor, X1)` with `R` coefficient | Catalan 672, factorial, double factorial, central binomial | ratio reduces to a rational function |
| P-recursive | `Lp` combination, polynomial coefficients | leaves 633-635, derangements 673, Motzkin / Schroeder rows | polynomial degrees bounded (`holo_degree_max`) |
| Mobius / Riccati | `div(add(mul(C,X1), C), add(mul(C,X1), C))` | leaf 235; continued-fraction convergents 729 | determinant `ad - bc != 0` |
| Divide-and-conquer | `add(mul(C, Xh<b>), F)` and multi-term `Xh<b1> + Xh<b2>` | Master theorem 683-686, Akra-Bazzi 687-688, Karatsuba 699, Strassen 700, median-of-medians 698 | `a >= 1`, `b >= 2`, `f` polynomially bounded |
| Newton / Heron / Halley | `sub(X1, div(f(X1), fp(X1)))` | rules 715-717, 723-725 (Babylonian, reciprocal, inverse square root) | `fp` is the derivative of `f` |
| Aitken / Steffensen written by hand | `sub(Y0, div(pow(sub(Y1,Y0),2), sub(sub(Y2, mul(2,Y1)), Y0)))` | rules 770, 774 | window indices consecutive |
| Richardson window | `sub(mul(2**p, Y_2n), Y_n)` over `2**p - 1` | rules 780-781 | scale `p` literal |
| Euler transform | `sum(N, C0, Cinf, mul(S, div(Delta**N Y0, 2**(N+1))))` | rules 168, 785; row 811 | alternating sign `S` |
| Logistic / quadratic map | `mul(mul(C, X1), sub(C1, X1))`, `add(pow(X1, C2), C)` | rows 77-78 (logistic, Mandelbrot), rules 738, 741 (orbit, conjugacy) | constants literal |
| Linear congruential / modular map | `mod(add(mul(C, X1), C), C)` | Hull-Dobell period criterion (7.12, added from the literature, not a catalog row); leaf 646 (mod m) | literal modulus |
| Collatz-type piecewise | `sel(T, add(..), add(..))` on parity | leaf 740; row 63 (Collatz) | piecewise affine, literal moduli |
| Partial sum of a term | `sum(N, C, N, class)` with class `G`, `P`, `Z`, `H`, `S` | P05 rows (Faulhaber, geometric, telescoping, binomial); hand-off to SST ladder Y (10.4) | bounds literal / symbolic |
| Binomial / Stirling transform | `sum(K, C0, N, mul(binom(N,K), Y_K))` | rules 824-825, Newton series 823 | binomial weights literal |
| Generating function head | `sum(N, C0, Cinf, mul(Yn, pow(V, N)))`, `... / fact(N)`, `... / pow(N, s)` | rules 39-41 (OGF/EGF/DGF) | head `ogf`/`egf`/`dgf` or the explicit sum |
| EMA / momentum / Adam | `add(mul(C, X1), mul(C, Y0))`, `div(X, sub(C1, pow(C, N)))` | P16 rules (EMA, momentum, bias correction), rows 1232-1233 | `beta` in `[0, 1)` literal or `$param` |
| Function sequence | `call:f_n(V)` with `pow(V, N)`, `sin(mul(N, V))`, `mul(N, exp(neg(mul(N, V))))` | P13.C02 rows (36 flat) | index-dependent family over `V` |

## 6.5 Level-wavefront batching (async, lane-parallel)

As in the GST: nodes of equal `height` are independent, so Stage B runs one batch per height level (`RegexSet.matches` per line, sharded over `2^k` lanes, `k = min(n - min + 1, MAX_PARALLEL_LANES)`), then level `h+1` starts. Definition analysis (Stage C) follows the same levels (the class of a body needs the classes of its operands). Across *functions* and across *requests* there is no ordering. Results are independent of lane count.

## 6.6 Textual matching path (`$eval`, strings, catalog text)

For expression **text** there is no AST yet. The SQT uses the regex engine as a lexer and then the compiler's Pratt parser:

```
token regex (ASCII_ONLY, BYTES), one RegexSet over token classes:
  NUMBER   ::= (?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)(?:[eE][+-]?[0-9]+)?
  IDENT    ::= [A-Za-z_][A-Za-z_0-9']*
  OP       ::= \*\*|//|\.\.|!!|<-{1,3}|-{1,3}>|>=|<=|!=|~|[-+*/%^<>=!&|(),\[\]:.;_]
  STRING   ::= "(?:[^"\\]|\\.)*"
  KEYWORD  ::= sum_|prod_|lim|limsup|liminf|inf|O|Theta|Omega|Delta|nabla|ogf|egf|dgf|rsolve|Aitken
```

The catalog dialect: `a_n = 5*a_(n-1) - 6*a_(n-2), a_0 = 1, a_1 = 4` (initial-value clauses after commas), `a_(n+1) = g(a_n)`, `T(n) = 2*T(n/2) + n`, `sum_(k=0..n) f(k)`, `prod_(p|n)`, `C(n, k)`, `n!`, `n!!`, `(a)_n`, `(a; q)_n`, `F_n` named sequences, `Theta(...)`, `O(...)`, `a_n ~ b_n`, `lim_(n->inf)`, `limsup`, `OGF: ...`, `(n >= 1)` domain suffixes, and `terms (n = 0, 1, ...): 1, 4, 14, ...` term lists (parsed as **oracle data**, never as part of the definition). The subscript operator `_` followed by `(` ... `)` or an identifier lexes as an index; `inf` is a keyword only inside bounds and `->` targets. The Pratt parser yields a definition plus a request node; domain suffixes become `SqDomain` constraints; initial clauses fill `SqDef.initial`. Plans are cached by the **canonical hash** of the token stream; the text is capped by `max_eval_text_bytes` (`E16046`). Because only linear-time engines are used, hostile text cannot trigger ReDoS.

## 6.7 Intrinsic binding table (`SqtBindingTable`)

A static table mapping **request heads, library functions and descriptive-entry names** to Sequence Tree leaves, for leaves that cannot be recognized from shape alone (the 370 name-shaped rows):

| Family | Bound intrinsics / modules |
| :--- | :--- |
| Request heads | `rsolve`, `recurrence`, `nth_term`, `closed_form`, `seq_limit`, `limit_seq`, `limsup`, `liminf`, `ogf`, `egf`, `dgf`, `asymptotics`, `growth`, `partial_sums`, `accelerate`, `aitken`, `wynn_epsilon`, `shanks`, `richardson`, `euler_transform`, `levin`, `cvz`, `steffensen`, `period`, `pisano`, `cycle_detect`, `$eval("a_n = ...")`, `$seq` / `$rec` (**PENDING CONVENTION**) |
| Named integer sequences | `$std::advmath` combinatorics-prob and number-theory libraries: `fibonacci`, `lucas`, `pell`, `jacobsthal`, `tribonacci`, `padovan`, `perrin`, `catalan`, `bell`, `motzkin`, `schroeder`, `delannoy`, `stirling1`, `stirling2`, `eulerian`, `lah`, `derangements`, `partitions`, `bernoulli`, `euler_numbers`, `genocchi`, `totient`, `mobius`, `sigma`, `von_mangoldt`, `farey`, `collatz`, `look_and_say`, `recaman`, `thue_morse`, `kolakoski`, `stern`, `hofstadter` |
| Special functions / constants | `$std::math`, `$std::numerics` (`Gamma`, `zeta`, harmonic numbers, `binomial`, `factorial`) -> P05, P06, P12 rows |
| Orthogonal three-term families | `legendre`, `chebyshev_t/u`, `hermite`, `laguerre` constructors -> P03.C01 recurrence rows |
| Iteration methods | `newton`, `halley`, `secant`, `bisection`, `agm`, `fixed_point`, `continued_fraction` -> P09.C02 rules |
| Linear algebra | `$std::linalg` `matrix_power`, `eigvals`, `companion`, `jordan` -> rungs R4, L8, C1 |
| Summability / acceleration | `cesaro`, `abel_sum`, `borel_sum` (kept by the SST), `aitken`, `wynn_epsilon`, `richardson`, `levin` -> P10 |
| Stochastic | `random_walk`, `markov_chain`, `stationary`, `martingale`, `ergodic_mean` -> P14 |
| Layers / ML | Sentinel schedule registry (`cosine_schedule`, `warmup`, `ema`, `adam_bias_correction`, `noise_schedule`) -> P16 rows |

An expression intrinsic with **no** binding and no shape match is `Opaque` (4.5).

## 6.8 Catalog pattern sets and permanent ids

The regex patterns for every catalog entry are **generated, not hand-written**, and are expected to live beside this spec in the same layout as the derivative engine ([`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md)): `sequences-regex.csv`, `sequences-regex-sets.csv`, `sequences-id-map.md`. **These files are not produced by this specification** (design only); their schema follows the derivative companion files.

**Permanent ids (design).** `sequences.md` has no id column, so the SQT allocates ids by the same word layout `word32 = bank << 16 | pid` with `bank = 0x0006` for the core catalog (bank table: Fourier engine section 3.2; 0x0000 belongs to the derivative id map) and `pid = block << 8 | slot`, where **`block` = global chapter index** (the 30 chapters, in catalog order, take blocks `0x00..0x1D`) and `slot` = position of the leaf in its chapter, appended **never reused**. The largest chapter (P06.C01, 129 leaves) fits in one 256-slot block, leaving blocks `0x1E..0xFF` (226 blocks) for growth and new chapters. A regex hit carries the permanent id, resolved to the leaf through the Sequence Tree's `pid_to_leaf[]` table, then to the 8-byte hot leaf (`SeqLeafHot`); ordinals change on rebuild, ids do not. **Key32 note** (*computed*): the FNV-1a keys reproduce the container's keys exactly (0 mismatches over 1255 leaves), 1242 distinct keys occur; 11 keys occur more than once (24 leaves), resolved by branch scope exactly as the container prescribes.

| Shard kind | Input | Output | Used by |
| :--- | :--- | :--- | :--- |
| `flat-*` | flat line of one AST node (6.3) | leaf class `K<n>` | node matching, `Multiline` |
| `chain-*` | flat line of a node whose children are classified | fusion state `F<pid>_<k>` | composite recognition (6.4) |
| `text-*` | expression text (6.6) | candidate leaf | `$eval` / string path |
| `name-*` | identifier / call / entry name | candidate leaf | binding table (6.7), name-shaped rows |

---

# 7. THE LADDERS: RECURRENCE SOLVING (R), LIMITS & ASYMPTOTICS (L), SUMMATION (S), ACCELERATION (T), CYCLES (C), FUNCTION SEQUENCES (F)

## 7.1 Order, rung contract and early exit

A request that is not satisfied by an exact table hit enters the ladder chosen by its kind: `Term`, `ClosedForm`, `Recurrence`, `GenFunc`, `Identity` -> **ladder R**; `Limit`, `LimSup`, `LimInf`, `Asymptotic`, `Growth`, `Monotone`, `ConvOrder` -> **ladder L**; `PartialSum`, `Product`, `Transform` -> **ladder S**; `Accelerate` -> **ladder T**; `Period` -> **ladder C**; `FunctionSeq`, `Stochastic` -> **ladder F**; `NamedLookup` is rung R1 alone. Each rung takes a (sub-)request and returns one of: **Result** (verified), **Reduced** (a strictly simpler sub-request, recorded in the trail), **Handoff** (a typed task for a peer engine), **Inconclusive** (a labelled non-result, ladder L only) or **Pass**. In the enum `SqTechnique` the rungs of ladder R are values `0..9`, L `16..27`, S `32..38`, T `48..55`, C `64..67`, F `80..85`.

| # | Ladder R rung | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| R1 | `Table` — PHF / regex flat match on the definition text, named sequences, solved-recurrence rows (7.2) | definition matches a leaf of P02, P05-P08, P09.C03, P11.C02, P15, P16 | no |
| R2 | `LinearConst` — constant-coefficient linear (homogeneous or with forcing): characteristic roots, exact repeated roots, undetermined coefficients (7.2) | class `Lc` | no |
| R3 | `GenFunc` — generating-function solution: rational OGF, partial fractions, algebraic / D-finite GF (7.3) | class `Lc`, `Lp`, or a given GF | yes |
| R4 | `MatrixPower` — vector recurrence, companion matrix, Cayley-Hamilton, fast doubling; always available for `Lc`/`System` as an `O(log n)` *evaluation* kernel (7.3) | affine state update | yes |
| R5 | `FirstOrder` — `a_n = r(n) a_(n-1) + g(n)`: summation factor, Gamma products, Mobius linearization (7.4) | class `Lr`, Mobius | yes |
| R6 | `Holonomic` — P-recursive: Petkovsek `Hyper`, d'Alembertian, closure properties, **the decided boundary** (7.4) | class `Lp` | yes |
| R7 | `DivideConquer` — Master theorem, Akra-Bazzi, unrolling on `n = b**k` (7.5) | class `Xh<b>` | yes |
| R8 | `NonlinearInvariant` — invariant search **only for the catalog's families** (7.5) | class `Q` | yes |
| R9 | `ImplicitSeq` — dominant balance, monotone bracket for implicit sequences (7.5) | implicit definition | yes |
| R10 | `ExactEval` — exact bigint/rational evaluation, memoized DP for triangles, **guess-and-prove**: a candidate recurrence from the terms is only accepted with a proof (7.5) | all above `Pass`, or the cost model prefers it | no (always last in the symbolic wish) |

| # | Ladder L rung | Applies when | Reorderable |
| :-: | :--- | :--- | :-: |
| L1 | `TableL` — limits table P04.C03, asymptotic table P12.C02, standard limits | expression or definition matches a leaf | no |
| L2 | `GrowthCompare` — Hardy-field growth hierarchy, Stirling, `a_n**(1/n)` (7.6) | terms are `Poly`, `Exp`, `Factorial` class | no |
| L3 | `Transfer` — limit of the real extension, **one direction only** (7.6) | node class `E` (real-extendable) | yes |
| L4 | `MonotoneBounded` — monotone convergence with a **proved** threshold (7.6) | eventually monotone, bounded | yes |
| L5 | `StolzCesaro` — `inf/inf` and `0/0` forms, converse-failure guard (7.6) | quotient `a_n / b_n` with strictly monotone `b_n` | yes |
| L6 | `CesaroMeans` — Cesaro, geometric means, Toeplitz regularity (7.6) | means of a convergent sequence | yes |
| L7 | `FixedPoint` — iteration: fixed points, multiplier, order, Banach / monotone invariant, basin (7.7) | `IteratedMap` | yes |
| L8 | `DominantRoot` — Poincare-Perron, Birkhoff-Trjitzinsky, **singularity analysis** of the GF (Darboux / transfer), saddle point (7.8) | recurrence or GF known | yes |
| L9 | `Subsequence` — `limsup`/`liminf`, cluster sets, residue-class subsequences, DNE witness (7.9) | oscillation suspected | yes |
| L10 | `Squeeze` — bounds from the bound table (7.6) | bounded oscillating factor times a null factor | yes |
| L11 | `NumericL` — exact evaluation + Richardson/Wynn estimate, flagged (7.15) | all above `Pass`, wish `Value` | no |

| # | Ladder S rung | Applies when |
| :-: | :--- | :--- |
| S1 | `TableS` — finite-sum rows P05, named infinite sums P06 | summand + bounds match a leaf |
| S2 | `LinRecSum` — partial sums of an exponential-polynomial sequence (decided class, 7.10) | class `Lc` solution |
| S3 | `AntiDifference` — `Delta**(-1)`, Gosper / Zeilberger via the SST ladder Y (10.4) | class `H` summand |
| S4 | `AbelParts` — summation by parts, Abel transformation (leaf 830) | product of a bounded-sum and a monotone factor |
| S5 | `GFConvolution` — Cauchy product as GF product, binomial/Stirling transforms (7.10) | convolution structure |
| S6 | `EulerMaclaurin` — asymptotic partial sums with remainder (hand-off to SST Y7) | smooth monotone summand |
| S7 | `NumericS` — exact partial sums + certified tail, flagged | all above `Pass` |

| # | Ladder T rung | Applies when (validity in 7.11) |
| :-: | :--- | :--- |
| T1 | `Aitken` | linear convergence, ratio `|r| < 1` |
| T2 | `Wynn` / Shanks (Pade via the functional-approximation tree) | sums of a few exponentials, meromorphic limits |
| T3 | `Richardson` | proved asymptotic scale `c_1 n**(-p_1) + ...` |
| T4 | `EulerTransform` (+ van Wijngaarden) | alternating, monotone terms |
| T5 | `Levin` / rho / theta | unknown error structure, logarithmic convergence |
| T6 | `CVZ` | alternating, terms are moments of a positive measure |
| T7 | `Steffensen` / Anderson | fixed-point iteration (acceleration *inside* the iteration) |

Ladders C and F are listed in 7.12 and 7.13. For `SqWish::Value` the cost model (9.2) may run R10/L11 before the symbolic rungs when a verified number to the tolerance is cheaper. For `SqWish::Symbolic` the ladder stops after the decided rungs with `closed_decided = Undecided` or `NoneInClass` (a proved absence **from a named class**, never "no closed form") plus the best partial result (the recurrence, the characteristic polynomial, the growth class), and never silently substitutes a number (`E16041` if nothing applies).

**Reduction measure and termination.** Every `Reduced` step must lower a well-founded measure `mu(request) = (recurrence_order, polynomial_degree, expression_nodes)` lexicographically, or be a recognized fixed form (a hypergeometric factor removed from an operator, a first-order reduction of a d'Alembertian). A rung that cannot show a decrease returns `Pass`. The global guard `ladder_budget` (target 128 rung applications per request) and `order_max` (target 64, the largest recurrence order any plan may handle symbolically) end every loop with `E16047`. Ladder L's verdict tests run **each at most once per sequence**.

## 7.2 Constant-coefficient linear recurrences (rung R2) and table lookup (R1)

**Table lookup** is the PHF hit of 6.1 on the definition text. A row with specific constants and initial values (`a_n = 5*a_(n-1) - 6*a_(n-2), a_0 = 1, a_1 = 4 -> 2*3**n - 2**n`, leaf 647) is an exact hit; with other initial values it reaches the family rule (leaf 609) and R2.

**Method (exact, no floating root finding).** Given `a_n = c_1 a_(n-1) + ... + c_k a_(n-k) + g(n)` with constant `c_i` (possibly `$param`-symbolic):
1. **Characteristic polynomial** `chi(x) = x**k - c_1 x**(k-1) - ... - c_k`; if `c_k = 0` the recurrence has lower true order and the first `m` terms are exceptions (`SqDomain.exceptions`, `n0` raised by `m`).
2. **Factorization over `Q`** (factor engine hand-off): rational roots by the rational root theorem; the remaining factors stay as irreducible polynomials. Roots are carried as **exact algebraic numbers** (`ExactAlg`: residue classes in `Q[x]/(m_i(x))`), compared by exact sign/resultant tests, never by floating approximations. Closed forms in radicals are emitted only when requested and the degree is at most 4 (Binet: `(phi**n - psi**n)/sqrt(5)`); otherwise the result is a **root sum** `a_n = sum_(chi(r)=0) A(r) r**n` with `A` a rational function over `Q`.
3. **Root-sum coefficient** (simple roots): from the rational OGF `P(x)/Q(x)` the coefficient of the root `r` is `r**(k-1) P(1/r) / chi'(r)`, i.e. `a_n = sum_r r**(n+k-1) P(1/r)/chi'(r)`. *Checked* (row 647): `P = 1 - x`, `chi = x**2 - 5x + 6`, roots 2, 3 give `-2**n + 2*3**n`; and for the tribonacci numbers (`P = x**2`, three roots, one real and a complex pair) the formula reproduces `0, 0, 1, 1, 2, 4, 7, 13, 24, 44, ...` to `9e-11` with numerically computed roots (the *planner* keeps the roots exact; the floating roots are only the check).
4. **Repeated roots, exact.** A root `r` of multiplicity `m` contributes `P_r(n) r**n` with `deg P_r <= m - 1` (leaf 611): the `m` coefficients are fixed, with the other roots', by the `k` initial values through a **confluent Vandermonde system over `Q(roots)`** (exact linear algebra; nonsingular because `{n**j r**n}` are linearly independent: certified by the **Casoratian** (leaf 827), whose non-vanishing is part of the certificate). *Checked*: `a_n = 6 a_(n-1) - 9 a_(n-2), a_0 = 1, a_1 = 0` has the double root 3 and `a_n = (1 - n) 3**n` (leaf 654: `1, 0, -9, -54, -243, -972, ...`); `a_n = 3 a_(n-1) - 3 a_(n-2) + a_(n-3), a_0 = 0, a_1 = 1, a_2 = 4` has the triple root 1 and `a_n = n**2` (leaf 653). The multiplicity is **never** guessed from near-equal floating roots: it is the multiplicity of the factor in the exact factorization.
5. **Complex roots.** A conjugate pair `rho e**(+- i theta)` gives `rho**n (A cos(n theta) + B sin(n theta))` (leaf 612); `A`, `B` are exact in `Q(roots)`; `cos(n theta)` is an `AllIntegers`-domain term (not a real-variable extension, 8.5).
6. **Forcing terms** (leaves 614-617): polynomial or exponential `g(n) = p(n) s**n` by undetermined coefficients; if `s` is a root of multiplicity `m` the particular solution carries the factor `n**m` (resonance, leaf 617). *Checked*: `a_n = 2 a_(n-1) + 2**n, a_0 = 0` is resonant (`s = 2` is a simple root) and `a_n = n 2**n`; `a_n = 2 a_(n-1) + 1` (leaf 655) has the fixed-point form `2**n - 1`; `a_n = 3 a_(n-1) - 2` gives `1 - 3**n` (leaf 656). Other forcing classes (`H`, `P` times `G`) go to R5/R6 (variation of parameters, leaf 828).
7. **Parameters.** With `$param` coefficients the plan stores the **case split**: for order 2, `Delta = c_1**2 + 4 c_2` selects `Delta > 0` (distinct real roots), `Delta = 0` (double root `c_1/2`, the term `(A + B n)(c_1/2)**n`), `Delta < 0` (complex pair); the guards are exact polynomial inequalities in the parameters (solve engine hand-off for higher orders).
8. **Stability** (leaf 619): all roots in `|r| < 1` iff `a_n -> 0` for all initial data, decided exactly by the Schur-Cohn/Jury criterion on `chi` (no root finding); feeds ladder L.

**Initial values and `n0`.** Initial values may be symbolic; the closed form is then a function of `(n, a_0 .. a_(k-1))`. The returned domain is `n >= n0` (`FromN0`) with **backward extension** (`negative_ext = 1`) exactly when `c_k != 0` (the recurrence can be run backwards): *checked*, `F(-1), F(-2), F(-3), ... = 1, -1, 2, -3, 5, -8, ...` equals `(-1)**(n+1) F(n)` for `n = 1..11`.

## 7.3 Generating functions and matrix power (rungs R3, R4)

- **Rational OGF theorem** (leaf 625): `a_n` satisfies a constant-coefficient linear recurrence iff `A(x) = sum a_n x**n` is rational; the recurrence of order `k` gives `A(x) = P(x)/Q(x)` with `Q(x) = 1 - c_1 x - ... - c_k x**k` and `deg P < k` (plus the forcing term's GF). Partial fractions (PF engine, 10.6) of `P/Q` over the factorization of `Q` give the closed form of R2 independently (two routes: R2 characteristic roots, R3 partial fractions; their agreement is a `Certificate`). Coefficient extraction of a rational function is `sum` over poles (leaves 626-627).
- **Algebraic and D-finite GFs.** `C(x) = (1 - sqrt(1 - 4x))/(2x)` (Catalan) satisfies `x C**2 - C + 1 = 0`: coefficients by Lagrange inversion / the binomial series (`C(2n, n)/(n + 1)`); algebraic GFs are D-finite, hence their coefficients P-recursive (leaf 634). EGFs (leaf 40) turn binomial convolutions into products (`e**(e**x - 1)` for Bell numbers); DGFs (leaf 41) turn Dirichlet convolution into products and are the object of the Mellin engine for summatory asymptotics.
- **Z-transform link.** `Z{a_n}(z) = A(1/z)` (leaves 628-632): the SQT's rational OGF is *the* Z-transform with `z -> 1/z`; the Z engine owns the region of convergence `|z| > rho` and the transform tables, the SQT owns the recurrence-to-rational-function step and the inverse (coefficient extraction in the stated annulus). Round trip (10.8): `Z{closed form}` computed by the Z engine must equal the SQT's rational function exactly.
- **Matrix power (R4).** `v_(n+1) = A v_n` gives `v_n = A**n v_0` by binary exponentiation in `O(k**3 log n)` ring operations (leaf 38, 620-622); **Cayley-Hamilton** (leaf 621) reduces it to `x**n mod chi(x)` in `O(k**2 log n)` (Fiduccia), and **fast doubling** for Fibonacci-type order 2 uses 3 multiplications per step (`F(2n) = F(n)(2F(n+1) - F(n))`, `F(2n+1) = F(n)**2 + F(n+1)**2`, leaf 623). The kernel is exact in `i64`/bigint/modular arithmetic; it is the **evaluation form** for a request that has no closed form or whose closed form is not exact in the target type (7.15). *Checked*: fast doubling gives `F(1000)` (209 decimal digits) equal to the iterated sum.

## 7.4 First-order forms, Mobius, hypergeometric terms and the holonomic boundary (rungs R5, R6)

**First order** (leaves 828-829): `a_n = r(n) a_(n-1)` with `r` rational: factor `r(j) = c prod (j + alpha_i)/prod (j + beta_i)`, then `a_n = a_0 c**n prod Gamma(n + 1 + alpha_i) ... / Gamma(...)` (Pochhammer ratio); *checked*: `a_n = (4n - 2) a_(n-1)/(n + 1), a_0 = 1` gives `1, 1, 2, 5, 14, 42, ...` and `C(2n, n)/(n + 1)` (Catalan, leaf 672). Inhomogeneous: `a_n = p(n) a_(n-1) + g(n)` has the summation-factor solution `a_n = P(n) (a_0 + sum_(k=1..n) g(k)/P(k))`, `P(n) = prod_(j<=n) p(j)`; the sum is a ladder-S request (Gosper decides it: closed form, or a **named finite sum**). *Checked*: `D_n = n D_(n-1) + (-1)**n` (derangements) has `P(n) = n!` and `D_n = n! sum_(k=0..n) (-1)**k/k!`, equal to the P-recursive definition (below) for `n <= 20` and to `round(n!/e)` for `n = 1..17` (domain `n >= 1`: the rounding form fails at `n = 0`, where `n!/e = 0.368`; the alternating-series bound `|D_n - n!/e| < 1/(n + 1) <= 1/2` is the proof).

**Mobius / linear-fractional recurrences** `a_n = (alpha a_(n-1) + beta)/(gamma a_(n-1) + delta)` (leaf 235; continued-fraction convergents 729): write `a_n = p_n/q_n` with `(p_n, q_n)` obeying the *linear* matrix recurrence with matrix `[[alpha, beta], [gamma, delta]]` (R4); the fixed points are the eigen-directions, and `(a_n - x_1)/(a_n - x_2) = lambda**n (a_0 - x_1)/(a_0 - x_2)` for distinct fixed points `x_1, x_2` (multiplier `lambda`). *Checked*: `a_(n+1) = 1/(1 + a_n), a_0 = 1` has `a_n = F(n+1)/F(n+2)` for `n < 25` and tends to `(sqrt 5 - 1)/2 = 0.6180339887` with error ratio `-0.381966004` against `-(0.618034)**2 = -0.381966011`.

**The P-recursive boundary, stated exactly.** A sequence is **P-recursive** (holonomic) if `sum_(i=0..k) p_i(n) a_(n+i) = 0` with polynomial `p_i` (leaf 633); its OGF is D-finite. Decided classes of rung R6:

| # | Class | Procedure | Decision |
| :-: | :--- | :--- | :--- |
| H1 | Constant-coefficient linear | R2 | complete: exponential polynomials |
| H2 | **Hypergeometric solutions** `a_(n+1)/a_n` rational | Petkovsek's `Hyper` (leaf 833) | **decides** whether the recurrence has hypergeometric solutions and returns *all* of them (up to constants); finite and exact over `Q(params)` |
| H3 | **d'Alembertian solutions** (solutions of products of first-order operators) | factor out hypergeometric solutions by H2, reduce the order, solve the first-order inhomogeneous remainder by summation factors (Abramov-Petkovsek) | decided: closed form as nested sums of hypergeometric terms, or a proof that no such solution exists |
| H4 | **Closure properties** (leaf 634): sum, Cauchy product, Hadamard product of P-recursive sequences | linear algebra (guessing with a proved order/degree bound) | decided: the result recurrence is *constructed*, so its certificate is the construction |
| H5 | **Equality** `a_n = b_n` of two P-recursive sequences | difference satisfies the combined recurrence; compare the first `max(order sum, N_0 + order)` terms where `N_0` is the largest positive integer root of the leading polynomial | decided, with the proved comparison horizon (stamp `Certificate`) |
| H6 | **Asymptotic form** (leaves 635, 891) | Birkhoff-Trjitzinsky shape `rho**n n**alpha (ln n)**beta exp(c n**gamma)` from the Newton polygon of the recurrence at infinity | shape and exponents decided; the **constant** of the leading term (a connection problem) is returned as a numeric enclosure with `rigorous = 0` unless a closed form row applies |
| — | Liouvillian solutions (Hendriks-Singer), arbitrary Galois-type questions | **not decided here** | `closed_decided = RecurrenceOnly`: the verified recurrence, the initial values, the asymptotic form and the exact evaluation kernel are returned; **never** "no closed form" |

*Checked*: the derangement recurrence `D_n = (n - 1)(D_(n-1) + D_(n-2)), D_0 = 1, D_1 = 0` (leaf 673) has the hypergeometric solution `n!` (the identity `n! = (n - 1)((n - 1)! + (n - 2)!)` holds for `n = 2..24`), so H2 finds it, H3 reduces the order and solves the remainder by the summation-factor formula above: `closed_decided = ClosedForm` (d'Alembertian), and `D_n` itself has **no hypergeometric** closed form (`NoneInClass` for H2 alone: `n!` is the only hypergeometric solution up to a constant, and `D_n` is not a multiple of it; the ratios `D_n/D_(n-1) = 2, 4.5, 4.889, 6.023, 6.996, ...` are not a rational function of `n`).

## 7.5 Divide-and-conquer, nonlinear invariants, implicit sequences and exact evaluation (rungs R7-R10)

**Divide-and-conquer (R7).** `T(n) = a T(n/b) + f(n)`: Master theorem cases 1-3 (leaves 683-685) with the regularity condition of case 3 checked (`a f(n/b) <= c f(n)`, `c < 1`) and the **gap** case reported (`f = n**(log_b a)/log n` is outside the cases: `T = Theta(n log log n)` for `2T(n/2) + n/log n`, leaf 686); **Akra-Bazzi** (leaf 687) for several branches `T(x) = g(x) + sum a_i T(b_i x + h_i(x))`: the exponent `p` solves `sum a_i b_i**p = 1`, `T = Theta(x**p (1 + integral_1^x g(u)/u**(p+1) du))`. *Checked*: `T(n) = T(n/3) + T(2n/3) + n` has `p = 1` (`1/3 + 2/3 = 1`) and `T = Theta(n log n)` (leaf 755); `T(n) = 2 T(n/2) + n, T(1) = 1` has the **exact** values `T(2**k) = 2**k (k + 1)` (`1, 4, 12, 32, 80, 192, ...`, verified for `k <= 11`) from unrolling on the subsequence `n = b**k` (domain `Subseq`). The result of a Master/Akra-Bazzi application is an `Asymptotic` statement (`Theta`), valid on **all** `n` only when monotonicity of `T` is proved (induction, leaf 696 for floors/ceilings); the exact form carries the `Subseq` domain. Subtractive recurrences `T(n) = a T(n - b) + f(n)` (leaf 695) and the Fibonacci-type algorithmic recurrence `T(n) = T(n-1) + T(n-2) + c ~ phi**n` (leaf 694) go to R2. Full-history recurrences (quicksort average, leaf 697) are reduced by the subtraction trick `n T(n) - (n - 1) T(n - 1)` to a first-order form (R5) with `H_n` in the solution.

**Nonlinear recurrences — invariant search only for the catalog's families (R8).** The planner does **not** search for invariants in general: nonlinear recurrences outside the table are `RecurrenceOnly` (verified definition plus exact evaluation), and an invariant is *never fitted to data*. The families with a known invariant or linearization (the catalog's iteration rules, P03.C01, P04.C03, P09.C02):

| Family | Invariant / linearization | Result |
| :--- | :--- | :--- |
| Mobius `a_n = (alpha a_(n-1) + beta)/(gamma a_(n-1) + delta)` | matrix power (7.4) | closed form, limit = attracting fixed point |
| Babylonian / Heron `x_n = (x_(n-1) + a/x_(n-1))/2` (leaf 723) | `y_n = (x_n - sqrt a)/(x_n + sqrt a)` obeys `y_n = y_(n-1)**2`, so `x_n = sqrt a (1 + y_0**(2**n))/(1 - y_0**(2**n))` | exact closed form over `Q(sqrt a)`, quadratic order, `e_(n+1) = e_n**2/(2 x_n)` |
| Newton for reciprocal / inverse square root (leaves 724-725) | `1 - a x_(n+1) = (1 - a x_n)**2`; analogous square law | exact error recursion |
| Squaring `a_n = a_(n-1)**2 + c` with `c = 0` or `c = -2` (conjugacy, leaf 741) | `a_n = a_0**(2**n)`; for `c = -2`, `a_0 = t + 1/t` gives `a_n = t**(2**n) + t**(-2**n)` | closed form, doubly exponential growth |
| Logistic map `r = 4`, `r = 2`, `r = -2` conjugacies (leaf 77) | `x_n = sin(2**n theta)**2` (`r = 4`) | closed form; chaos classification by Lyapunov exponent `ln 2` (leaf 713) |
| Sylvester `a_n = a_(n-1)**2 - a_(n-1) + 1` | `1/(a_n - 1) - 1/(a_(n+1) - 1) = 1/a_n` (telescoping invariant); `a_n = floor(c**(2**(n+1)) + 1/2)` | exact partial sums of `1/a_k`; the Sylvester constant by the doubly-exponential form |
| `a_n = a_(n-1) + 1/a_(n-1)` (dominant balance, leaf 890) | `a_n**2 = a_0**2 + 2n + sum 1/a_k**2` | `a_n ~ sqrt(2n)` |
| `a_n = ln(1 + a_(n-1))`, `a_0 > 0` (row 243) | neutral fixed point 0, `1/a_n - 1/a_(n-1) -> 1/2` (Stolz-Cesaro, L5) | `a_n ~ 2/n` |
| AGM `a_n = (a_(n-1) + b_(n-1))/2`, `b_n = sqrt(a_(n-1) b_(n-1))` (leaf 726) | nested intervals `b_n <= b_(n+1) <= a_(n+1) <= a_n`: monotone-bounded limit exists; value is the elliptic-integral expression (leaf 727) | existence proved by L4, closed value by table |
| Collatz-type piecewise maps (leaf 740) | none known | **no closed form, no termination claim** (7.12) |

*Checked*: the Babylonian invariant reproduces the exact iterates `1, 3/2, 17/12, 577/408, 665857/470832` to 60 digits (`y_0 = -0.1715728753`, `y_1 = 0.0294372515`); `a_n = a_(n-1) + 1/a_(n-1)`, `a_0 = 1` has `a_n/sqrt(2n) = 1.01004, 1.000158, 1.0000022` at `n = 10**2, 10**4, 10**6`; Sylvester's numbers `2, 3, 7, 43, 1807, 3263443, ...` satisfy the telescoping identity exactly and `sum_(k<8) 1/a_k = 1 - 1/(a_8 - 1)`.

**Implicit sequences (R9).** `x_n` defined by `G(n, x) = 0` in a bracket where `G(n, .)` is strictly monotone: existence and uniqueness by the intermediate value theorem on a proved bracket; asymptotics by dominant balance (leaf 890) or by inverting the leading asymptotic; the plan carries the bracket. No closed form is invented.

**Exact evaluation and guess-and-prove (R10).** (1) **Exact evaluation** of terms in `ExactInt`/`ExactRat` (bigint, rational) up to `eval_max` (target `10**6` bit operations scale; `O(log n)` kernel for linear recurrences, memoized DP for triangles). (2) **Guess-and-prove.** Berlekamp-Massey (leaf 637) or a Hankel/Pade solve over `Q` proposes a candidate recurrence from the first `2k + 8` exact terms; the candidate is **only a conjecture** until one of: (a) the sequence has a *definition* and the closed form passes the induction certificate (8.4) against it; (b) both sides are P-recursive and H5 decides equality; (c) the candidate is constructed by closure (H4). A candidate that cannot be proved is returned as `conjecture` in the trail and is **never** turned into a plan result. (3) The rung is always last for `Symbolic` wishes.

## 7.6 Limits: growth, transfer, monotone, Stolz-Cesaro, means, squeeze (rungs L1-L6, L10)

**Verdict discipline.** Every ladder-L request returns `SqLimitKind` with a **certificate** (below) or `Undetermined`; `Inconclusive` is recorded in the trail and *never retried*, never reported as divergence, and numeric evidence alone never decides a limit (L11 produces an estimate and a flag only).

- **L1 table** (P04.C03, 88 rows; P12.C02): `(1 + 1/n)**n -> e`, `n**(1/n) -> 1`, `n!`-ratios, recursive limits; the rows are decided answers and regression oracles.
- **L2 growth comparison** (Hardy-field order): `(ln n)**a << n**b << c**n << n! << n**n` for `a, b > 0`, `c > 1`; ratio `a_(n+1)/a_n` and root `a_n**(1/n)` limits (leaves 7-8) computed by the limits engine on the real extension; Stirling for factorial terms (leaf 876). The result is a `SqGrowthClass` with the leading constant when decided.
- **L3 transfer**: if the real extension `f(x)` has `lim_(x->inf) f(x) = L` then `lim_n f(n) = L`; the converse is false (`sin(pi n) -> 0` while `sin(pi x)` has no limit). Used **only in this direction**; a sequence limit proved by transfer is stamped with the implication. Not available for `Arithmetic` terms (`floor`, `%`, `phi(n)`), nor for closed forms with negative or complex roots (8.5).
- **L4 monotone-bounded**: converges (leaf 0) provided monotonicity holds **from a proved index `N0`**: by the sign of `Delta a_n` (a difference of closed forms, or the derivative of the real extension via the GST), by `a_(n+1)/a_n >= 1` for positive terms, or by induction on the recurrence with an invariant interval (`g([lo, hi]) subset [lo, hi]`, `g` monotone, 7.7). Boundedness likewise proved. Value: `sup` (increasing) / `inf` (decreasing), or the fixed point of `g`. Eventual monotonicity with an *unproved* `N0` yields `Inconclusive` (strict: `E16045`).
- **L5 Stolz-Cesaro** (leaves 4, 128, 129): `inf/inf` form requires `b_n` strictly increasing to `+inf`; `0/0` form requires `a_n -> 0` and `b_n -> 0` strictly decreasing; then `lim (a_(n+1) - a_n)/(b_(n+1) - b_n) = L` (finite or infinite) implies `lim a_n/b_n = L`. **Converse failure** (leaf 130): the converse is false, so when the quotient of differences has no limit the rung returns `Pass` for this route and **never concludes DNE** from it. *Checked*: `H_n/ln n -> 1` (quotient of differences `1/((n + 1) ln(1 + 1/n)) = 0.99950` at `n = 1000`, `0.9999950` at `n = 10**5`; the ratio itself is `1.0836`, `1.0501` at `n = 10**3, 10**5`: slow); `a_n = n + (-1)**n`, `b_n = n` has `a_n/b_n -> 1` but `(a_(n+1) - a_n)/(b_(n+1) - b_n) = 1 + 2(-1)**(n+1)` alternates `3, -1, 3, -1, ...` (verified for `n = 11..15`).
- **L6 Cesaro / Toeplitz** (leaves 5, 136, 798): `a_n -> L` implies `(a_1 + ... + a_n)/n -> L`; `a_(n+1) - a_n -> d` implies `a_n/n -> d`; geometric means for positive sequences; regular summability matrices preserve limits. The converse (a Cesaro limit implies a limit) needs a Tauberian condition (`n (a_n - a_(n-1))` bounded, leaf 799, 887): checked on the coefficients, else the verdict stays `Summable(Cesaro)`, never `Converges`.
- **L10 squeeze** (leaf 1): bound table (`|sin| <= 1`, `|cos| <= 1`, `{x} in [0, 1)`, `0 <= e**(-n) <= 1`), bounded factor times null factor (`(-1)**n/n -> 0`).
- **Certificates.** A `Finite` verdict carries one of: an explicit majorant `|a_n - L| <= g(n)` for `n >= N0` with `g -> 0` proved (the epsilon-N witness `N(eps) = g**(-1)(eps)`, verified at sample `eps` by exact comparison); the monotone-bounded pair; the exact closed form's limit; a theorem hypothesis list. `DoesNotExist` carries a witness: two subsequences with different limits (`(-1)**n`: even/odd), or unbounded oscillation, stamp `ProvenNoLimit`.

## 7.7 Iteration: fixed points, order and rate, Banach, basin (rung L7)

For `x_n = g(x_(n-1))` (an `IteratedMap`): (1) **fixed points** `g(x) = x` from the solve engine, exact over `Q` / algebraic; (2) the **multiplier** `lambda = g'(x*)` from the GST (hash-cons equal to the symbolic derivative): `|lambda| < 1` attracting with linear rate `|lambda|`; `lambda = 0` superattracting of order `q` equal to the first non-vanishing derivative order, `e_(n+1) ~ g**(q)(x*)/q! e_n**q`; `|lambda| > 1` repelling; `|lambda| = 1` neutral (leaf 705: higher-order analysis or `Inconclusive`, e.g. `g(x) = x - x**3` gives `x_n ~ 1/sqrt(2n)`); (3) **global convergence** by the **Banach contraction principle** (leaf 18, 714): a closed interval `I` with `g(I) subset I` and `|g'| <= q < 1` on `I` (GST interval bound, proved) gives a unique fixed point, the a-priori bound `|x_n - x*| <= q**n/(1 - q) |x_1 - x_0|` and the a-posteriori bound `q/(1 - q) |x_n - x_(n-1)|` (both rigorous), or by a **monotone invariant**: `g` increasing and `g(I) subset I` gives a monotone sequence converging to a fixed point (not necessarily unique); (4) period-`p` orbits: multiplier `prod g'(x_i)` (leaf 707); chaotic regimes (Lyapunov exponent, leaf 712) are reported as `Oscillating`/`Mode`, never as a limit.

**Order of known methods** (the fusion of 6.4 supplies the leaf): Newton at a simple root order 2 with `e_(n+1) ~ f''/(2 f') e_n**2` (leaf 715; multiple root: linear, ratio `1 - 1/m`); Halley order 3 (717); secant order `phi = 1.618...` (718); Steffensen order 2 without derivatives (719, 774); bisection linear with ratio 1/2 (720); Banach linear (714). The **empirical order** `ln(e_(n+1)/e_n)/ln(e_n/e_(n-1))` is a cross-check only. *Checked* (Example 17.2): Newton for `x**2 - 2` from `x_0 = 1` has `e_(n+1)/e_n**2 = 0.5, 0.3333, 0.35294, 0.353553` approaching `1/(2 sqrt 2) = 0.3535534`, and empirical order `2.2575, 1.9839, 1.99975`.

## 7.8 Asymptotics of recurrences and coefficient sequences (rung L8)

- **Poincare-Perron** (leaf 636): for `a_n + c_1(n) a_(n-1) + ... + c_k(n) a_(n-k) = 0` with `c_i(n) -> c_i` and characteristic roots of **distinct moduli**, `a_(n+1)/a_n` tends to a characteristic root for every solution with infinitely many nonzero terms; for constant coefficients with a unique dominant root of multiplicity `m`, `a_n ~ C r**n n**(m-1)`. Moduli are compared by **exact** algebraic sign tests; equal moduli (a complex pair, or `r` and `-r`) give an oscillating growth `rho**n (A cos(n theta + phi))` and a `Growth` class `Oscillating` with `limsup`/`liminf` by 7.9.
- **P-recursive sequences** (Birkhoff-Trjitzinsky, leaves 635, 891): shape and exponents from the Newton polygon (H6, 7.4); the constant `C` is a connection coefficient returned as an enclosure (`rigorous = 0`) unless a catalog row gives it.
- **Singularity analysis (rung `Singularity`)**: `[x**n] A(x)` from the nearest singularity of `A` (Pringsheim, leaf 883: for nonnegative coefficients the radius of convergence is a singularity), with the transfer theorem (Flajolet-Odlyzko, leaf 881; Darboux, leaf 880): `A(x) ~ c (1 - x/rho)**(-alpha)` in a Delta-domain gives `a_n ~ c rho**(-n) n**(alpha - 1)/Gamma(alpha)`; for `rho` and `alpha` the planner calls the **residue engine** for the singular set and local type (10.5) and the **series engine** for the analytic continuation / Delta-domain condition (10.4); the Delta-domain condition is a *hypothesis* proved by that hand-off, otherwise the plan returns only the exponential growth rate `1/rho` (`Growth` request, `Exp` class: Cauchy-Hadamard on the radius) with `rigorous = 1` and no polynomial factor. *Checked* (catalog row 48): `C_n = C(2n, n)/(n + 1)`, singularity of `(1 - sqrt(1 - 4x))/(2x)` at `x = 1/4` of exponent `1/2`, `C_n ~ 4**n/(sqrt(pi) n**(3/2))`: ratio exact/asymptotic `0.8978, 0.98886, 0.998876` at `n = 10, 100, 1000` (predicted `1 - 9/(8n)`: `0.8875, 0.98875, 0.998875`).
- **Saddle point / Hayman admissibility** (878-879) for entire GFs (Bell numbers); **Meinardus** (884), **Hardy-Ramanujan-Rademacher / circle method** (885-886): `p(n) ~ e**(pi sqrt(2n/3))/(4 n sqrt 3)` as a table row; *checked*: the ratio `p(n)/asymptotic` is `0.9386, 0.9563, 0.9690` at `n = 50, 100, 200` (`p(100) = 190569292`), approaching 1 as `1 - O(1/sqrt n)`: the row is an `Asymptotic` statement with the stated relative error, `rigorous = 0` for the constant's error term unless the Rademacher series is requested.
- **Euler-Maclaurin for sequences** (leaf 874, 875): harmonic numbers `H_n = ln n + gamma + 1/(2n) - 1/(12 n**2) + ...` (row), with the remainder bound of the SST ladder Y7 (constant-sign condition). *Checked*: `H_1000 = 7.485470860550345`, expansion through `-1/(12 n**2)` agrees to `9e-15`.
- **Asymptotic equivalence** (leaf 871-873): `a_n ~ b_n` preserved by products, quotients and powers but **not** by sums, differences or exponentials; the planner applies those rules with the stated validity (an `Asymptotic` result is never subtracted or exponentiated without a refined expansion).

## 7.9 `limsup`, `liminf`, subsequences and cluster sets (rung L9)

`limsup a_n = lim_N sup_(n >= N) a_n` (leaf: P04.C01 limit-point and cluster-set rules), owned here for the series engine's root test and Cauchy-Hadamard formula (10.4). Procedure: (1) **Piecewise / residue classes**: if `a_n` is piecewise by `n mod m`, the cluster set is the union of the class limits (each by the ladder); (2) **Linear recurrence with roots on the circle of the dominant modulus**: `a_n = rho**n (A cos(n theta) + B sin(n theta))`; if `theta/pi` is rational (`theta = 2 pi p/q`) the sequence `cos(n theta + phi)` takes finitely many values (periodic, ladder C) and the cluster set is that finite set; if `theta/pi` is **irrational** the values are dense (Weyl, leaf 43) and the cluster set of `R cos(n theta + phi)` is `[-R, R]` with `R = sqrt(A**2 + B**2)`, `limsup = R`, `liminf = -R` (for `rho = 1`; for `rho > 1` the sequence is unbounded with `limsup |a_n| = infinity`); *checked*: `cos(n)` over `n <= 2*10**5` has maximum `0.9999999998` and minimum `-0.99999999994`, consistent with the dense cluster set `[-1, 1]` (a finite sample proves nothing: the claim rests on the irrationality of `1/pi`); (3) **Root test** `limsup |a_n|**(1/n)`: from the dominant root modulus (7.8) or the growth class; (4) **DNE witness**: `limsup != liminf` produces the `DoesNotExist` verdict with the two subsequences (stamp `ProvenNoLimit`).


## 7.10 Summation and partial sums of sequences (ladder S)

A `PartialSum` request `s_n = sum_(k=lo..n) a_k` (including the accumulation loops of 4.4 and the `+++` operator) first classifies the **term** `a_k`. The **summation decision boundary** (Gosper S3, Zeilberger S4, residue sums S6, Euler-Maclaurin S7, Poisson S8, the infinite-series convergence ladder Z) is **owned by the series engine** ([`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md) 7.9-7.10); the SQT sends the term as a `SeriesRequest` (kind `FiniteSum` / `PartialSums` / `InfiniteSum`, 10.4) and receives a closed form, a named object (`H_n`), `RecurrenceOnly` or `Undecided`. What the SQT decides itself:

| # | Class | Procedure | Decision |
| :-: | :--- | :--- | :--- |
| P1 | **Exponential polynomials** (solutions of constant-coefficient recurrences, class `Lc`) | `sum_(k<=n) P(k) r**k` closed form by differencing the geometric sum (`r != 1`) or Faulhaber (`r = 1`, degree `d` gives degree `d + 1`); the sum of a linear recurrence sequence of order `k` is a linear recurrence sequence of order `<= k + 1` with characteristic polynomial `(x - 1) chi(x)` (leaf 644) | **complete**: always a closed form in the same class; if `1` is a root of `chi` of multiplicity `m` the polynomial part rises by one degree (resonance) |
| P2 | Polynomial terms | Newton series / falling factorial basis (`Delta**(-1) x**(k falling) = x**((k+1) falling)/(k + 1)`, leaves 819-823), Faulhaber rows (leaf 25) | complete |
| P3 | Hypergeometric terms (class `H`) | **SST ladder Y** (Gosper decides, 10.4): closed form, or proved *no hypergeometric antidifference* (`NoneInClass`; `sum 1/k` gives the named `H_n`, which is *not* "no closed form") | decided by the series engine |
| P4 | Convolution `c_n = sum_k a_k b_(n-k)` | product of GFs (leaf 642): OGF for the plain Cauchy product, EGF for the binomial convolution; closed form when both GFs are rational/algebraic | decided for the classes of 7.3 |
| P5 | Products `prod_(k<=n) a_k` | hypergeometric `a_k` -> Gamma products; otherwise `exp(sum ln a_k)` when the sum exists in closed form and `a_k > 0` proved | decided on the hypergeometric class |
| P6 | Abel transformation (leaf 830) | `sum a_k Delta b_k` by parts, used for conditionally convergent sums (Dirichlet/Abel tests are the series engine's) | structural |
| P7 | Binomial / Stirling / Euler transforms | `b_n = sum_k C(n, k) a_k` has EGF `e**x A(x)` (leaf 824, 825) | decided on the GF classes |

*Checked*: `sum_(k=0..n) F_k = F_(n+2) - 1` (characteristic `(x - 1)(x**2 - x - 1)`, order 3; verified for `n <= 49`); `sum_(k=1..n) k**2 = n(n+1)(2n+1)/6` (verified `n < 100`); the Gosper certificate `T_k = k!` for `k k!` and the residue sum for `1/(n**2 + 1)` are the series engine's (SST 17.7). An infinite sum request on a sequence `a_k` (the *value* of a series) goes to the SST with the sequence's growth class as a hint (L2) to shortcut Z1/Z4/Z5. **Accumulation to closed form** (4.4): the loop is replaced only when the type is integer/bigint/rational or the request is policy `ByTolerance`; the closed form is guarded by `lo <= hi + 1` (empty range) and by the overflow horizon `N_fit` (7.15).

## 7.11 Transformations and acceleration with validity (ladder T)

The transformations are the catalog's part P10 (39 rules, 11 oracle rows). A request `Accelerate(s, kind)` or an automatic choice by the **convergence-mode classification** of the sequence: the **ratio of successive differences** `r_n = (s_(n+1) - s_n)/(s_n - s_(n-1))` is classified `Linear` (`r_n -> r`, `|r| < 1`), `Logarithmic` (`r_n -> 1`), `Alternating` (`r_n -> -1`... or sign-alternating differences), `Oscillatory` (no limit). **When `s` has a definition the mode is proved** from the asymptotic scale by ladder L (L2/L8); when `s` is data-driven (a loop's runtime values) the classification is advisory, the transformation is applied at run time with an a-posteriori estimate, and the result is marked `Float` with `err_is_rigorous = 0`.

| Method (catalog leaf) | Valid for | Exact for | Fails / guard | Rigorous? |
| :--- | :--- | :--- | :--- | :--- |
| **Aitken** `Delta**2` (770-773) | linear convergence, ratio `r` with `|r| < 1` (772: `t_n -> L` and `(t_n - L)/(s_n - L) -> 0`) | `s_n = L + c r**n` (771) | **logarithmic convergence** (773: ratio `-> 1`: improves the constant only); small denominators `s_(n+2) - 2 s_(n+1) + s_n`; divergent input returns an **antilimit** | a posteriori only |
| **Shanks / Wynn epsilon** (775-779) | sums of a few exponentials; meromorphic limits | `e_k` exact for `s_n = L + sum_(i<=k) c_i r_i**n` (776); `epsilon_(2k)**(n)` is the `[n + k / k]` Pade approximant (779) | singular rule when two entries coincide (778); numerically unstable in floating point (amplifies rounding) | only for Stieltjes series (bracketing, SST 7.11), else heuristic |
| **Richardson** (780-784) | proved scale `s_n = L + c_1 n**(-p_1) + c_2 n**(-p_2) + ...` | eliminates the leading term: `(2**p s_(2n) - s_n)/(2**p - 1)` | scale not proved; terms of a different form | needs the scale proved by L8/L2 |
| **Euler transform / van Wijngaarden** (168, 785, 786) | alternating series with monotone terms | `sum (-1)**n a_n = sum (-1)**n Delta**n a_0/2**(n+1)` | non-monotone or non-alternating terms | transformed tail inherits the alternating bound |
| **Levin t/u/v, rho, theta** (789-792) | unknown error structure; rho for logarithmic convergence | model sequences (790) | requires a good remainder estimate `omega_n` | heuristic |
| **Cohen-Villegas-Zagier** (787) | alternating sums whose terms are moments `a_k = integral x**k d mu` of a positive measure on `[0, 1]` | error `~ (3 + sqrt 8)**(-n)` | moment condition not proved | yes for the CVZ class |
| **Steffensen / Anderson** (719, 774, 803) | fixed-point iterations: acceleration *inside* the iteration | quadratic convergence at simple fixed points | derivative-free; needs the iteration pure | local proof via the multiplier |
| **Summability** (793-799: Cesaro, Holder, Abel, Borel, Euler `(E, q)`, Tauberian) | divergent or oscillating input | regular methods | **never** upgrades to `Converges` without a Tauberian condition | the SST owns the verdict |

**Acceleration is for convergent sequences only.** Applied to a divergent sequence it returns the **antilimit**, a summability value, not a limit: Aitken on the partial sums `2**(n+1) - 1` of `1 + 2 + 4 + ...` gives exactly `-1` (verified in rationals, every window); the plan then returns `Summable(Aitken)`, flagged, `verdict` unchanged. **Numerical stability**: the transformed value needs `Delta**2 s_n`, so the planner estimates the digits lost (`~ log10(|s_n|/|Delta**2 s_n|)`) and, when the inputs are exact (`ExactRat`), evaluates in exact rational arithmetic (the Wynn table below is computed in `Fraction`); otherwise it widens the working precision or reports `Float` with the loss estimate.

*Checked* (rows 808-815, all reproduced): **Aitken** on `ln 2 = sum (-1)**k/(k + 1)`: `s_11 = 0.6532106782` (error `-4.0e-2`), Aitken at `n = 9` `0.6930657507` (error `-8.1e-5`); Leibniz `pi/4`: `s_11 = 0.7646006915`, Aitken at `n = 9` `0.7853516796` (error `-4.6e-5`), twice-iterated at `n = 7` `0.7853977157` (error `-4.5e-7`); **Wynn** `epsilon_8` of `s_3 .. s_11` (exact rationals) `0.7853981601` (error `-3.3e-9`); **Euler transform** of `ln 2`, 15 terms of `sum 1/((n+1) 2**(n+1))`: `0.6931453746` (error `-1.8e-6`), 20 terms `-4.4e-8`; **Richardson** for `sum 1/k**2`: `R(10), R(20), R(40) = 1.642558757, 1.644324682, 1.644779770` against `pi**2/6 = 1.644934067`; **exactness**: `s_n = 2(1 - 2**(-n))` gives `2` for every window. **Failure case** (leaf 773): Aitken on `s_n = sum_(k<=n) 1/k**2` (logarithmic, ratio `-> 1`) at `n = 40`: error `-2.47e-2` becomes `-1.20e-2`, the ratio `(t_n - L)/(s_n - L) = 0.488` stays near `1/2` instead of tending to `0`: the planner's mode classification (ratio of differences near 1) selects Richardson/rho instead and records that Aitken's hypothesis fails.

## 7.12 Cycles, periodicity and decidability limits (ladder C)

A `Period` request asks for the eventual period `lambda` and pre-period `mu` of `a_n`, or the reduction `a_n = a_(mu + (n - mu) mod lambda)`.

- **C1 linear recurrences modulo `m`** (leaf 646): the sequence of states `(a_n, ..., a_(n+k-1)) mod m` is **purely periodic iff the last coefficient `c_k` is invertible mod `m`** (the companion matrix `M` is then in `GL_k(Z/m)`), and the period is the **multiplicative order of `M`**. Computed **exactly, without scanning**: `m = prod p**e` gives `lambda = lcm_p lambda(p**e)`; each `lambda(p**e)` divides a bound `B` from the group order (`|GL_k(F_p)|` times `p**(k(e-1))`, and for Fibonacci the classical `pi(p) | p - 1` if `p = +-1 (mod 5)`, `pi(p) | 2(p + 1)` if `p = +-2 (mod 5)`, `pi(p**e) | p**(e-1) pi(p)`); the order is the smallest divisor `d` of `B` with `M**d = I` found by trial on the prime factorization of `B` (factor engine, number-theory service) with the modular matrix-power kernel (`O(k**3 log B)` per test). Brute scanning up to `m**k` states is the **oracle** for small `m`, not the plan. The reduction `n mod lambda` is emitted as `SEQ_PERIOD_REDUCE`. *Checked* (catalog row 680): Pisano periods `pi(2), pi(3), pi(4), pi(5), pi(10) = 3, 8, 6, 20, 60`, `pi(50) = 300`, `pi(100) = 300`, `pi(250) = 1500`; the bound `pi(m) <= 6m` holds for **every** `m <= 200` (scan), with equality exactly at `m = 10, 50` in that range (and `m = 250` beyond it: `pi(250) = 1500 = 6 * 250`); the catalog's phrase "equality iff `m = 2*5**k`" is true for `k >= 1` (the case `k = 0`, `m = 2`, has `pi(2) = 3 != 12`), so the verifier records the oracle row with the **side condition `k >= 1`** (stamp `TermsChecked` for the range checked); Fibonacci mod 10 repeats with period 60 (`0, 1, 1, 2, 3, 5, 8, 3, 1, 4, 5, 9, ...`, checked over two periods).
- **C2 iterated maps on a finite state space** (Brent / Floyd): for `x_(n+1) = f(x_n)` on a finite set (residues, bounded integers) find the pre-period `mu` and period `lambda` in `O(mu + lambda)` time and `O(1)` memory; the state is the hash-consed tuple of the last `k` terms. A cap `cycle_max` states ends the search with `E16047`; **an unbounded state space (`i64` without a modulus, bigint) is never "decided" by finding no cycle**. Linear congruential generators `x_(n+1) = (a x_n + c) mod m`: **Hull-Dobell** (added from the literature; not a catalog row): the period is the full `m` for every seed iff `gcd(c, m) = 1`, `a - 1` is divisible by every prime factor of `m`, and by `4` when `4 | m`; the planner evaluates the criterion exactly and uses Brent as the oracle. *Checked*: `x -> 5x + 3 (mod 16)` visits all 16 residues and returns to `0` (`0, 3, 2, 13, 4, 7, 6, 1, 8, 11, 10, 5, 12, 15, 14, 9`), and the criterion agrees with an exhaustive scan for all `(a, c)` and `m in {9, 10, 12, 16}`; `x -> 5x + 4 (mod 16)` has `gcd(4, 16) != 1` and Brent returns `mu = 0, lambda = 4`; `x -> x**2 + 1 (mod 255)` from `2` gives `mu = 0, lambda = 6`; `x -> x**2 + 1 (mod 1000003)` from `2` gives `mu = 1173, lambda = 116`.
- **C3 automatic and morphic sequences**: a recurrence `t_(2n) = t_n, t_(2n+1) = 1 - t_n` (Thue-Morse, row 61) is 2-automatic: closed form `popcount(n) mod 2`, OGF of `(-1)**(t_n)` equal to `prod_(k>=0) (1 - x**(2**k))` (*checked* for the first 64 coefficients), subsequence/period structure by the finite automaton; the same detection covers Stern, Golomb and Kolakoski-type self-referential rows (P02.C02) *by name*.
- **C4 Skolem-Mahler-Lech structure** (leaf 639): the zero set `{n : a_n = 0}` of a linear recurrence over a field of characteristic 0 is a finite union of arithmetic progressions plus a finite set; for **nondegenerate** recurrences it is finite. **Decidability limits (stated, not hidden):** whether a given recurrence has *a* zero (the Skolem problem) is known to be decidable only for small orders in the literature (order at most 4 over `Q`); this engine implements the exact decision for **order <= 2** (degenerate/nondegenerate analysis of the root ratios) and for higher orders returns the **structure theorem plus a bounded search to `skolem_horizon`** labelled `TermsChecked`, with `closed_decided = Undecided` beyond it. The positivity question `a_n > 0` for all `n` is likewise decided by the dominant-root analysis only when a **unique dominant real root** has a positive coefficient (rung L8), else `Undecided`.
- **Not decidable here (labelled, never a result):** termination or cycles of Collatz-type maps (leaf 740, row 63: *conjectured* to reach 1). The planner provides **bounded verification** with the explicit range: *checked*: `n = 27` takes 111 steps; among `n <= 10**4` the longest orbit is `n = 6171` with 261 steps; the stamp is `TermsChecked` for `n <= 10**4` and the general claim is `Undecided`.
- **Eventually periodic by number theory**: the continued fraction of `x` is eventually periodic iff `x` is a quadratic irrational (Lagrange, leaf 731; `sqrt(d)` has a purely periodic tail after the first term with a palindromic period); the decimal expansion of `p/q` is eventually periodic with period `ord_q'(10)` (`q'` = `q` with factors 2 and 5 removed): both give exact `Period` results.

## 7.13 Sequences of functions and stochastic sequences (ladder F)

**Function sequences** `f_n(x)` (P13, 89 leaves): the request names the mode: `Pointwise` (limit per `x`, with a **case split on `x`** returned as a piecewise function: `x**n` on `[0, 1]` tends to `0` for `x < 1` and `1` at `x = 1`; the limit function is discontinuous), `Uniform` (`sup_x |f_n - f| -> 0`), `L**p`, almost everywhere. Procedure: (1) pointwise limit per `x` by the limits engine; (2) **uniform**: the supremum `M_n = sup |f_n - f|` by critical points (GST: `f_n' = 0`) and boundary values, then `M_n -> 0` by ladder L; *checked*: `x**n (1 - x)` on `[0, 1]` has maximum at `x = n/(n+1)`, value `(1/(n+1)) (n/(n+1))**n = 0.0350494, 0.00366051, 0.000367696` at `n = 10, 100, 1000`, against `1/(e n) = 0.0367879, 0.00367879, 0.000367879`: converges uniformly to `0` (row 999); `x**n` on `[0, 1)` has `sup = 1` for every `n` (not attained): pointwise but **not** uniform on `[0, 1)`, uniform on `[0, a]` for each `a < 1` (row 984); (3) theorems with guard predicates: **Dini** (monotone, continuous limit, compact), **Weierstrass M-test** (leaf 17, series of functions), Arzela-Ascoli (equicontinuity, leaf 949), uniform limit preserves continuity (leaf 941); (4) **interchange guards** for `lim integral`, `lim d/dx`, `lim lim`: uniform convergence on a bounded interval, dominated convergence (limits engine), uniform convergence of the derivatives; the standard failure is **escaping mass**: `n e**(-n x)` on `[0, 1]` has `integral = 1 - e**(-n) -> 1` but tends to `0` pointwise for `x > 0` (no integrable dominating function): the interchange is refused (`E16045` in strict mode), (5) **`L**p` mode**: `||f_n||_p` by the integral engine; `f_n = n**(1/p) 1_([0, 1/n])` has `||f_n||_p = 1` for every `n` and tends to `0` a.e. and in measure but **not** in `L**p` (row 1018); (6) the **Gibbs phenomenon** of Fourier partial sums at jumps (leaf 958) prevents a uniform claim across a jump (SST 7.6).

**Stochastic sequences** (P14, 95 leaves; P16 schedules): results carry `exactness = Statistical` (or `ExactRat` for exact finite-state quantities) and an explicit **mode** (almost surely, in probability, in distribution, `L**p`); *no statistical statement is ever promoted to a number*. Procedures: **Markov chains** (rule 1053): `pi_n = pi_0 P**n` exact in rationals by the matrix-power kernel, the stationary `pi = pi P` by the solve/eigen engines (exact over `Q` for rational `P`), convergence rate = the modulus of the second-largest eigenvalue (eigen engine), and the chain's **period** `d` (gcd of cycle lengths) from ladder C (`d > 1`: `pi_n` does not converge, its Cesaro mean does); **random walks**: exact closed forms for `P(S_(2n) = 0) = C(2n, n)/4**n ~ 1/sqrt(pi n)` (row 1080; *checked*: exact/asymptotic `0.98758, 0.99875, 0.999875` at `n = 10, 100, 1000`, predicted `1 - 1/(8n)`) and the recurrence-by-divergence argument (`sum` diverges in `d = 1`); **martingale convergence** (Doob): `sup E|M_n| < infinity` is a hypothesis proved from exact moment recurrences (otherwise `Inconclusive`); **ergodic averages** (Birkhoff, Weyl equidistribution, leaves 43, 1064): statement with mode `a.e.`; **Robbins-Monro** (leaf 1077): conditions `sum a_n = infinity, sum a_n**2 < infinity` are checked on the step-size sequence by the series engine; **schedules** (P16): EMA, momentum, warmup, cosine, diffusion `abar_t`, bias correction are *deterministic* sequences with closed forms (R2/R5) and are the common `State-update loop` of 4.4: for the Adam bias-correction factor `1/(1 - beta**t)` with `beta = 0.999` the plan gives `1000.0000, 100.4508, 10.5033, 1.5815` at `t = 1, 10, 100, 1000` (row 1232) and the limit `1` with rate `beta**t`. Monte Carlo (seeded, deterministic) is allowed only as a flagged `Float` estimate for the `Value` wish, never as a proof.

## 7.14 Difference calculus and sequence transforms (rungs S2-S5, R1)

`Delta a_n = a_(n+1) - a_n`, `nabla`, shift `E` with `Delta = E - 1` (leaves 819-821): a `Transform` request is exact algebra on closed forms: `Delta (u v)(n) = u(n) Delta v(n) + v(n + 1) Delta u(n)` (rows 853-855, product, quotient, Leibniz rules); **polynomial sequences**: a sequence is a polynomial of degree `<= d` iff `Delta**(d+1) a = 0` (leaf 822), decided *symbolically from the definition* (the closed form differences to zero), not from sampled terms; **Newton series** `a_n = sum_k C(n, k) Delta**k a_0` (leaves 823, 847; finite for polynomial sequences, formal otherwise); the **antidifference** `Delta**(-1)` (leaf 831) is the summation request of 7.10; the **Casoratian** (leaf 827) certifies linear independence of a solution basis (R2); first-order linear difference equations (829) are R5. Rising/falling factorial bases, the indefinite sum of falling factorials and the antidifference of binomial coefficients (rows 849-851) are table rows. The discrete derivative registry rows of the SEQ domain (10.9: `Delta F_n = F_(n-1)`, `Delta H_x = 1/(x + 1)`) are the second source for the identity checks. The discrete Fourier transform of a sequence (leaf 838) and sampling (leaf 843) are Fourier-engine hand-offs.

## 7.15 Integer-valued guards: exactness, overflow and the cheap-form horizon

The SQT's soundness for **integer-valued** sequences rests on three explicit mechanisms.

1. **Exactness lattice** (8.3): `ExactInt` (bigint) `<=` `ExactRat` `<=` `ExactAlg` `<=` `ExactSym` are exact; `Interval` is rigorous; `Asymptotic` is a statement `~`/`Theta`; `Float` has no guarantee. A result moves **only downward** and only with a trail entry (the planner never silently replaces an exact kernel by a floating closed form).
2. **Overflow horizon `N_fit`.** For a definition with declared integer width `w` (`SqDef.int_width`) the largest index with `|a_n|` representable is computed **exactly by evaluation** in bigint until the first exceedance (cheap: a handful of terms for exponential growth), for polynomial growth by the closed form, and the *kernel's* intermediate values are checked the same way (matrix-power / doubling intermediates; `N_kernel <= N_fit`). *Checked values*: Fibonacci `F(92) = 7540113804746346429` fits `i64` and `F(93) = 12200160415121876738` does not (it fits `u64`, `F(94)` does not); `2*3**n - 2**n` fits `i64` for `n <= 39`; `(1 - n) 3**n` for `n <= 36`; Catalan numbers (`C(2n, n)/(n + 1)`) for `n <= 35`; `n!` for `n <= 20`. The emitted kernel carries `SEQ_OVERFLOW_GUARD(n > N_fit)`: beyond the horizon it falls through to the *original* definition, which traps/wraps exactly as the source specifies, or promotes to bigint when the request type is bigint.
3. **Cheap-form horizon `n_ok`.** A floating closed form is exact for an integer-valued sequence only up to a computable index. *Checked*: `round(phi**n/sqrt(5))` in IEEE doubles first fails at **`n = 71`** (gives `308061521170130` for `F(71) = 308061521170129`); hence for a request of integer type the plan emits **fast doubling / matrix power** (exact, `O(log n)`), and a floating Binet only for a `Value` wish with a stated relative tolerance, with `n_ok = 70`, `err_bound ~ (n + 3) 2**(-52)`, `exactness = Float`, `err_is_rigorous = 0`. Modular requests (`a_n mod m`) use the modular kernel or the period reduction of C1 (no overflow by construction).

Other guards: **division** in closed forms (`F(n) = (phi**n - psi**n)/sqrt(5)` is an integer but intermediate algebraic numbers are not machine numbers: the exact algebraic evaluation uses `Q(sqrt 5)` arithmetic); **negative index** extension (8.2); **empty range** (`lo > hi + 1`); **index type** overflow of `n` itself (`n` up to `I64_MAX`).

---

# 8. COMPOSITION, DOMAINS, EXACTNESS & VERIFICATION

## 8.1 Result composition over the tree

| Combinator | Result | Order / class | Domain | Exactness | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `c * a` | `c * closed form` | same | same | same | same recurrence |
| `a + b` | sum of closed forms | order `<= k_a + k_b`; characteristic polynomial = lcm | intersection | worst of the two | exponential polynomials closed (P1) |
| `a * b` (termwise) | product | order `<= k_a k_b`; roots `r_i s_j` (leaf 643) | intersection | worst | Hadamard product of D-finite is D-finite (leaf 634) |
| Cauchy / binomial convolution | GF product (leaf 642) | order `<= k_a + k_b` (OGF) | `n >= n0_a + n0_b` | worst | EGF for the binomial convolution |
| shift `a_(n+s)` | same closed form at `n + s` | same | `n0 - s` | same | no new recurrence |
| subsequence `a_(m n + r)` | roots `r_i**m` (leaf 645) | order `<= k` | `FromN0` rescaled / `Subseq` | same | limit equals the limit of `a_n` when it exists |
| partial sum | 7.10 | order `<= k + 1` (leaf 644) | `n >= n0` | same | decided for exponential polynomials |
| composition with an index map `a_(g(n))` | substitute (requires `g` integer-valued increasing) | — | `{n : g(n) in domain}` | same | not a recurrence in general |
| binomial / Stirling transform | EGF multiplication (824-825) | — | same | same | |
| `limit` combinators | limit laws (sum, product, quotient `B != 0`, power `A > 0`; leaves P04.C01) | — | eventually | worst | each law is a guard predicate, no law is used without its hypothesis |
| `limsup` combinators | `limsup (a + b) <= limsup a + limsup b`, equality if one converges | — | — | — | 7.9 |
| `lim` interchange with a sum/integral | uniform / dominated convergence guard (7.13) | — | — | — | refused without the guard |

## 8.2 Index-domain propagation

Every result carries an **`SqDomain`** (3). Rules: (1) propagation uses 8.1; (2) a closed form's `n0` is the largest of the operands' `n0` and the **positions of exceptions** (the first `m` terms where `c_k = 0` lowered the true order, a row stated for `n >= 1`, a division by `n - c` at the integer `c`); (3) **negative-index extension** is stated: `negative_ext = 1` exactly when the last coefficient is invertible (backward run), `2` when an analytic extension is part of the row (`Gamma`-based `C(x, k)`), else `0` and an evaluation at a negative index is `E16044`; (4) **piecewise definitions** give a union of `Residue` / threshold domains that must cover the requested range or the missing indices are exceptions; (5) **`Eventually` domains** (asymptotic statements, monotonicity) carry `n0_proved`: a statement "for all large `n`" without a proved threshold has `n0_proved = 0` and cannot license a `rigorous` bound (it is a labelled estimate); (6) a divide-and-conquer exact form is `Subseq` (`n = b**k`) until monotonicity extends it; (7) evaluation of a plan outside its domain raises `E16044` (`SEQ_DOMAIN_GUARD`), except that the emitted code may **fall back to the original definition** (guarded strength reduction, 4.4).

## 8.3 Exactness grades and policy (replaces the truncation policy)

| Grade | Meaning | Examples |
| :--- | :--- | :--- |
| `ExactInt` | arbitrary-precision integer values / kernel | `F(1000)` (209 digits), `C(2n, n)` |
| `ExactRat` | exact rationals | `a_n` of a first-order recurrence with rational data, Wynn table on rational input |
| `ExactAlg` | algebraic numbers via minimal polynomials | Binet over `Q(sqrt 5)`, characteristic roots, `Pisot` limits |
| `ExactSym` | symbolic in `$param` / index with exact algebra | closed forms with the discriminant case split |
| `Asymptotic` | `~`, `Theta`, `O`, `Omega` statements with stated constant and threshold | Stirling, Master theorem, `C_n ~ 4**n/(sqrt(pi) n**(3/2))` |
| `Interval` | rigorous enclosure | tail bound after exact partial sums |
| `Float` | floating value with an estimate, not rigorous | floating Binet (`n_ok = 70`), accelerated data-driven sequences |
| `Statistical` | statement in a probabilistic mode | a.s. limit, law, `L**p` |

| Policy | Meaning | Default for |
| :--- | :--- | :--- |
| `Exact` | closed form / exact kernel, no approximation | recurrences, named sequences |
| `FixedHorizon` | the user states `N`: the first `N` terms exactly | `Term` / table requests |
| `ByTolerance` | smallest index whose certified remainder is `<= tol`; requires a bound (`SqBound`), else the plan refuses with `E16047` instead of guessing | `Value` wishes for limits / sums |
| `Adaptive` | horizon doubled until two consecutive certified enclosures agree to `tol`, `eval_max` as the cap | numeric rung L11 / S7 |

A statement `a_n ~ b_n` always travels with the **threshold and the constant** (or `NaN` if unknown); `drop_domain()` and `drop_exactness()` are explicit operations recorded in the trail (the emitted function then has no domain/exactness claim).

## 8.4 Verification stamps (soundness contract)

**Contract:** a result leaves Stage E only with a stamp other than `Unverified`.

| Stamp | How it is earned | Strength |
| :--- | :--- | :--- |
| `Tabulated` | exact catalog hit with all guards satisfied and constants bound | catalog trust (the build-time test of 18.4 re-derives every oracle row) |
| `TermsChecked` | the first `N` terms (target `N = max(2 k + 8, 32)`) of the closed form equal the first `N` terms of the **definition** (the original code, or the catalog's term list) in exact arithmetic; for catalog rows with a term list the listed terms are compared too | exact evidence on the range, not a proof for all `n` |
| `PointChecked` | asymptotic or floating statement compared with the exact value at `n_points` deterministic indices spread geometrically (`10**2 .. 10**6`), within the stated bound plus `tol` | numerical evidence, no better than the bound |
| `Certified` | a **rigorous** bound (`SqBound.rigorous = 1`, threshold proved) encloses an independently evaluated exact value, or a monotone-bounded pair with proved `N0`, or a Banach a-priori bound | proof of the enclosure / limit |
| `Certificate` | an exact algebraic **induction certificate**: substituting the closed form into the recurrence gives the zero element of the ring `Q(roots)[n]` (or the rational-function identity, the Gosper/WZ certificate, the Casoratian non-vanishing) **and** the first `k` initial values agree; or an exact generating-function identity (R2 versus R3 versus the Z engine); or H5's decided equality | exact, valid for all `n >= n0` |
| `ProvenNoLimit` | a witness (two subsequences with different limits, unbounded oscillation, divergent subsequence) with its hypotheses proved | negative result |
| `Unverified` | only under `allow_unverified = 1` | never published silently |

**Closed-form verification (substitute and check).** For a closed form `c(n)` of a recurrence `a_n = F(n, a_(n-1), ..., a_(n-k))`: (1) **symbolic residual**: `R(n) = c(n) - F(n, c(n-1), ..., c(n-k))` is reduced in the normal form of `Q(roots)[n]` (exponential-polynomial arithmetic: `r**n` terms are independent symbols, `r**(n-1) = r**n / r`); `R = 0` identically proves the recurrence for all `n >= n0 + k`; (2) the `k` initial values by exact evaluation; (3) the first `N` terms against the definition (the **oracle**: the original recursive code run with bigint arithmetic, or the catalog term list) as `TermsChecked` — a second, independent route that catches a wrong `n0`, a wrong exception list, and a wrong integer type. Steps (1)+(2) give `Certificate`; (3) alone gives `TermsChecked`. For limits and asymptotics the stamp is `Certified` (rigorous bound with proved threshold), `PointChecked` (numeric spread), or `Tabulated`.

A **stamp failure** (residual not zero, term mismatch, point check beyond the bound) discards the result, records the failing rung in the trail, and **continues the ladder**; if nothing else works the request ends in `E16043` (never in a wrong sequence). Stamps do not upgrade each other: a `TermsChecked` result stays `TermsChecked` however many terms agree. Stamps are independent per result and run as parallel tasks.

## 8.5 Real-extension, branch and integer-domain sensitive identities

A sequence closed form is an identity on **integers**; its natural real extension may differ. Rules: (1) `(-1)**n` is the sign head `alt(n)`, **not** `cos(pi n)` for transfer purposes (the two agree on integers, differ elsewhere, and only `cos(pi n)` has a real extension); (2) closed forms with a **negative or complex characteristic root** have `RealExt` forbidden (`(-2)**x` is not real): the transfer rung L3 is skipped and the **limit rungs use the sequence form** (7.6, 7.8); (3) **Binet** `(phi**n - psi**n)/sqrt 5` holds for all `n` in `Z` with `psi = -1/phi` (`negative_ext = 1`) but `phi**x - psi**x` for non-integer `x` is complex; (4) identities with `floor`, `round`, `%` (`D_n = round(n!/e)` for `n >= 1`) are valid on a stated domain with the proof of the bound that makes the rounding exact; (5) `Gamma`-based extensions (`C(x, k)`, `x!`) are valid for the `RealExt` class only on `x > -1` (poles of `Gamma` at the negative integers); (6) `a**(1/n)`-type terms use the principal real root for `a > 0` only; (7) two closed forms that agree on integers are *equivalent results*; the verify step compares them on `n0 .. n0 + N`, never as real functions.

---

# 9. PLANNING: COST MODEL, CHEAPEST-METHOD CHOICE, CSE, PLAN CACHING

## 9.1 Plan-level optimizations

- **One definition, many requests**: a solved definition answers `Term`, `ClosedForm`, `Limit`, `Growth`, `PartialSum`, `GenFunc` and `Period` requests of the same `inst_key` from one root set / one kernel; a request with different initial values reuses the **structure** (characteristic roots, case split) and recomputes only the instance (9.3).
- **Strength reduction of recursion and loops** (4.4): `fib(n - 1) + fib(n - 2)` (`O(phi**n)` calls) -> fast doubling / matrix power (`O(log n)`), guarded by domain and `N_fit`; a counted state-update loop of `n` steps -> the kernel when `n` is large (threshold from the cost model) and the loop otherwise; accumulation loops of integer type -> closed form guarded by `lo <= hi + 1` and `N_fit`.
- **Period reduction**: `a_n mod m` with a decided period `lambda` becomes `a_(n mod lambda)` from a table of `lambda` entries when `lambda <= table_max`, else the modular kernel.
- **Batch evaluation**: a vector of indices evaluates the closed form / kernel in one vectorized pass (shared exponent chains for `r**n`).
- **Hoisting** of loop-invariant requests (4.4); **dead request elimination**: a request whose result is unused, whose range is empty, or whose sequence is identically zero from the structure (`c_k = 0` with zero initial values) is removed.
- **Common summand sharing**: several partial sums of the same term with different bounds share one antidifference `T_k` (`T_(b+1) - T_a` per request).

## 9.2 Cost model and method dispatch

The planner estimates, per rung, `cost(r) = c_match(r) + P_pass(r) * (cost of the rest) + c_verify(r)`; the ladder order of 7.1 is the default because `c_match` grows along it. Costs in model units (target-tunable, not measurements): `c_table = 2`, `c_lin = 20 + 3 k + factor(chi)`, `c_gf = 40 + PF peer latency`, `c_mat = 15 + k**3 log n`, `c_first = 25`, `c_holo = 150` (Petkovsek), `c_dc = 20`, `c_nl = 10` (table of families), `c_exact = 5 + terms * bits`, `c_limit = 30` (+ peer), `c_sing = 120` (+ peer), `c_accel = 40`, `c_cycle = 60 + states`, `c_verify = 10 + N`. The dispatch decisions that matter:

| Situation | Choice | Reason |
| :--- | :--- | :--- |
| exact table hit, any wish | `Table` | `O(1)` |
| constant-coefficient linear recurrence | R2 closed form for analysis (limit, growth, domain), R4 kernel for evaluation | closed form is symbolic; the kernel is exact and `O(log n)` |
| integer-typed `Term` request with `n` possibly above `n_ok` | R4 kernel (fast doubling / matrix power), never floating Binet | exactness (7.15) |
| small constant `n` known at compile time | exact evaluation (R10), fold the value | cheaper than a closed form |
| `Value` wish for a limit, geometric convergence with a *proved* rate | numeric first (exact terms + Banach a-priori bound) when tolerance `>= 1e-8` | tens of terms |
| first-order `a_n = r(n) a_(n-1)` | R5 product / Gamma | exact, no root finding |
| P-recursive outside H1-H3 | `RecurrenceOnly` + R10 kernel; do not search again | boundary reached (7.4) |
| slow (logarithmic) convergence | Richardson / rho (T3, T5), not Aitken | Aitken's hypothesis fails (7.11) |
| linear convergence with ratio `|r| < 1` | Aitken / Wynn (T1, T2) | fastest, exact on one/few exponentials |
| alternating monotone | Euler / CVZ (T4, T6) | error `(3 + sqrt 8)**(-n)` |
| `Period` request on a finite state space | C1 (linear mod `m`) before C2 (Brent) | exact order beats scanning |
| proved-negative `NoneInClass` | skip that rung on re-plan | never search a proved-negative space |
| `Undecided` after `ladder_budget` | exact evaluation if allowed, else `E16041` | budget exhausted |

Default budgets (*target*, not measurements): ladder budget 128 rung applications and 5 ms planning wall time per request on a worker lane; `order_max` 64 (recurrence order handled symbolically); `holo_degree_max` 16; `eval_max` `10**6` (terms for exact evaluation of non-kernel definitions); `cycle_max` `2**24` states; `skolem_horizon` 4096; `N` of `TermsChecked` `max(2 k + 8, 32)`; `n_points` 12; hand-off wait deadline 50 ms before the plan proceeds without that rung (`E16048` recorded only if the rung was mandatory). Exceeding the *ladder or wall* budget raises `E16047` and leaves the exact-evaluation fallback available.

## 9.3 Plan caching per function with the sequence definition as key

Plans are cached **per function** by the *definition*, in two levels (target):

| Level | Key | Content | Invalidated by |
| :--- | :--- | :--- | :--- |
| **Structure** | `struct_key = H(kind, order, canonical body without initial values, coefficient class, int_width)` | characteristic polynomial, exact roots, case split, growth class, dominant root, recurrence form of partial sums, Pisano order structure, `N_fit` as a function of the initial-value magnitude class | the structure changes (a coefficient or the body) |
| **Instance** | `inst_key = H(struct_key, initial values, n0, base cases, forcing term)` | the closed form with fitted coefficients, domain, exactness, kernel, `N_fit`, `n_ok`, stamp | any initial value / `n0` / forcing change |
| **Plan** | `plan_hash = H(inst_key, request kind, wish, domain, policy, dtype, tol, rules_sha, peer SHAs, O-level)` | the `SeqPlan` with its trail | any of the above, a Sequence Tree SHA change, a peer SHA change |

The per-function summary (`FunctionSeqSummary`) lists `(def_slot, inst_key, plan_hash)`; the **shared L1 cache** is keyed by `inst_key` alone, so two functions that define the *same* sequence (the same canonical text) share one solved definition and one set of stamps while keeping separate summaries and call-site guards. A change of only the initial values reuses the structure level (no new factorization), which is the common case in parametric sweeps. Cache keys include the Sequence Tree SHA-256 and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans. The canonicalizer of 4.2 makes the key insensitive to spelling (`a[n-1]`, `a_(n-1)`, `f(n - 1)`), to forward/backward form, and to operand order of commutative operators.

## 9.4 CSE, canonicalization and rewrite hygiene

Hash-consed sub-expressions share definitions across requests. Before planning, the **simplifier** performs only sequence-preserving rewrites: constant folding, `n**1 -> n`, `n**0 -> 1`, power combination, cancellation of common factors in rational coefficients (gcd), `r**(n+1) -> r r**n`, collection of like exponential terms, factoring a common `n**m` out of a polynomial part, index shifts that normalize the recurrence to its forward/backward canonical form. Every rewrite is **domain-aware**: cancelling `(n - 1)` in `(n**2 - 1)/(n - 1)` creates the exception `n = 1` (recorded in `SqDomain.exceptions`), and a recurrence normalized by dividing by `p_k(n)` records the integer roots of `p_k` as singular indices (where the recurrence cannot be run forward uniquely); the closed forms of the original and the reduced definition must agree on the common domain (checked by `TermsChecked`).

---

# 10. CROSS-ENGINE HAND-OFFS

All hand-offs are **`$async` typed requests** answered through a `$handle`; none blocks the executing routine or another lane. They follow the protocol of the IST (`IstHandoff`, [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md) section 10) and the SST (`SstHandoff`, [`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md) section 10), specialised here:

```vetra
$struct: SqtHandoff {
    u64 request_id;           # content hash of the typed payload: replies are pure functions of it (cacheable, deterministic)
    u8  engine;               # SqtPeer: 0 Deriv, 1 Integral, 2 Limits, 3 Residue, 4 Series, 5 PartialFractions, 6 FuncApprox, 7 Transform, 8 Solve, 9 FactorExpand, 10 Matrix, 11 NumberTheory
    u64 deadline_tc;          # $tc coordinate after which the planner proceeds without this rung
    u64 peer_tree_sha_lo;     # SHA prefix of the peer's frozen tree the plan was made against (stale detection)
    u8  mandatory;            # 1: a missed deadline is E16048; 0: the rung is simply skipped
}
```

A reply that arrives after its deadline is **ignored for this plan** but kept in the memo cache. A peer SHA change invalidates exactly the plans that recorded that peer's rule ordinals. The peer files follow the `<catalog>-shadow-tree-engine.md` convention.

| # | Peer engine | Document |
| :-: | :--- | :--- |
| 0 | Derivative GST | [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md) |
| 1 | Integral Shadow Tree | [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), catalog [`integrals.md`](../../calculus/integral/integrals.md) |
| 2 | Limits engine | [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md), catalog [`limits.md`](../../calculus/limits/limits.md) |
| 3 | Residue engine | [`residues-shadow-tree-engine.md`](../../calculus/residues/residues-shadow-tree-engine.md), catalog [`residues.md`](../../calculus/residues/residues.md) |
| 4 | Series engine | [`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md), catalog [`series.md`](../series/series.md) |
| 5 | Partial-fractions engine | [`partial-fractions-shadow-tree-engine.md`](../partial-fractions/partial-fractions-shadow-tree-engine.md), catalog [`partial-fractions.md`](../partial-fractions/partial-fractions.md) |
| 6 | Functional-approximation tree | [`functional-approx-shadow-tree-engine.md`](../functional-approx/functional-approx-shadow-tree-engine.md), catalog [`functional-approx.md`](../functional-approx/functional-approx.md) |
| 7 | Transform engines (Z = generating function; Mellin = Dirichlet series; Fourier = Poisson / DTFT; Laplace = Watson) | [`z-shadow-tree-engine.md`](../../transforms/z-tranform/z-shadow-tree-engine.md), [`mellin-shadow-tree-engine.md`](../../transforms/mellin-transform/mellin-shadow-tree-engine.md), [`fourier-shadow-tree-engine.md`](../../transforms/fourier/fourier-shadow-tree-engine.md), [`laplace-shadow-tree-engine.md`](../../transforms/laplacian/laplace-shadow-tree-engine.md), [`hankel-shadow-tree-engine.md`](../../transforms/hankel-transform/hankel-shadow-tree-engine.md) |

## 10.1 Derivative GST: real-extension derivatives, multipliers, supremum points

The SQT uses the SST's layout unchanged: `DerivRequest { u32 expr; u32 var; u8 order; u8 want; u64 tc; }` / `DerivReply { u32 plan; u32 expr; u8 nonvanishing; u8 status; }` ([SST 10.1](../series/series-shadow-tree-engine.md)). Used for: the **sign of `f'` on `[N0, inf)`** for the real extension of a term (monotonicity from a proved index, L4, `nonvanishing` supplies strictness); the **multiplier** `g'(x*)` and the first non-vanishing higher derivative of an iteration map (order of convergence, 7.7); the check that `fp` in a Newton fusion is the derivative of `f` (hash-cons equality with the plan's symbolic derivative); critical points of `f_n` for the supremum norm of a function sequence (7.13); the mean value theorem for differences (leaf 840) relating `Delta a_n` to `f'(xi)`. In the other direction the GST treats a **solved sequence** (a closed form with its domain) as an `Index`-class factor and differentiates with respect to *continuous parameters* (`$param` fields of a recurrence, e.g. the sensitivity of `a_n(p, q)` to `p` through the closed form), never with respect to the discrete index.

## 10.2 Integral engine: comparison tails, Euler-Maclaurin, norms

The SQT calls the IST's `IstAsyncService.plan` (`integrate(...)`, `IstWish`, tolerance) for: `integral(N..inf) f` of the integral test and its tail inequalities (leaf 875, `integral(N+1..inf) f <= R_N <= integral(N..inf) f`), the integral term of Euler-Maclaurin (leaf 874), `||f_n||_p`, `integral f_n` for function sequences (7.13), Laplace's method for `n!`-type asymptotics (leaf 876-877). The reply's `conv` (`Absolute`/`Conditional`/`Divergent`) is the verdict used by tail bounds. **Cycle guard**: a sequence request whose plan needs an integral whose plan needs the *same* sequence (equal `request_id`) is cut at depth 2 (the inner request uses the exact-evaluation rung).

## 10.3 Limits engine: real-variable transfer and the LST `Sequence` request

The LST (rung 12) hands a request to the SQT when a `Sequence` limit is **definition-driven** (a recurrence, an iteration, a `limsup`/`liminf`, a growth class) rather than an expression in `n`. The layout is the LST/IST `LimitRequest { u32 expr; u32 var; u8 point_kind; f64 point; u8 side; u64 tc; }` with `point_kind = 6` (`LstPoint.Sequence`, `view = 2`) and the reply in the LST vocabulary `LimitReply { u8 kind; u32 value; u32 leading_coeff; i32 leading_exp; u8 rigorous; u8 status; }`, `kind` = `SqLimitKind` (0 finite, 1 `+inf`, 2 `-inf`, 3 unsigned infinity, 4 DNE, 5 oscillating, 6 undetermined, 7 mode); `leading_coeff`, `leading_exp` carry `a_n ~ c n**e` when decided (growth class `Poly`/`PolyLog`). In the other direction the SQT sends **`LimitRequest` with `point_kind = 1`** (`+inf`) for the **real extension** of a term (transfer, L3, one direction only), for ratio and root limits `lim a_(n+1)/a_n`, `lim a_n**(1/n)` (L2), and for the limits inside Stolz-Cesaro quotients (L5); the LST owns expression limits, the SQT owns recurrence/iteration/oscillation. **Cycle guard**: LST -> SQT -> LST on the same `request_id` is cut at depth 2 (the inner request is answered by the exact rung and flagged).

## 10.4 Series engine: adopted `SeqLimitRequest`, `SeqInfoRequest`, accelerators and sums

**The SST's three PENDING layouts are adopted unchanged** ([SST 10.5](../series/series-shadow-tree-engine.md)); `SeqInfoReply` and the native superset are added:

```vetra
$struct: SeqLimitRequest { u32 term; u32 index; u8 which; u64 tc; }         # which: 0 lim, 1 limsup, 2 liminf, 3 lim of ratio, 4 lim of root           (SST layout, view 1)
$struct: SeqLimitReply   { u8 kind; u32 value; u8 rigorous; u8 status; }    # kind: 0 finite, 1 +inf, 2 -inf, 3 does not exist, 4 oscillating bounded    (SST layout, view 1)
$struct: SeqInfoRequest  { u32 term; u32 index; u8 want; u64 tc; }          # want: 0 monotonicity from N0, 1 recurrence (holonomic), 2 partial-sum asymptotics, 3 Stolz-Cesaro quotient  (SST layout, view 1)
$struct: SeqInfoReply    { u8 monotone; i64 n0; u8 n0_proved;               # want 0: monotone = 1 non-decreasing, 2 non-increasing, 0 none proved; n0 the proved threshold
                           u16 rec_order; u16 rec_degree; u32 rec_prog;     # want 1: P-recursive recurrence (order, polynomial degree, coefficient program handle)
                           u32 asym; u8 rigorous; u8 status; }              # want 2/3: asymptotic expression handle (a_n ~ c n**e ...), status 0 ok, 1 undecided, 2 not applicable

$struct: SeqRequest {                                                        # native request: superset of the three above
    u8  view;                                    # 0 native, 1 SST layout (SeqLimit/SeqInfo), 2 LST/IST LimitRequest layout (10.3)
    u32 def_slot; u32 term; u32 index;           # definition handle (or 0) / term expression / index variable
    u8  kind;                                    # SqReqKind
    u8  which;                                   # SeqLimitRequest.which for kind Limit/LimSup/LimInf; SeqInfoRequest.want for Monotone/Asymptotic/GenFunc
    i64 n_lo; i64 n_hi; u8 wish; f64 tol; u8 policy;
    u64 tc;
}
$struct: SeqReply {
    u32 expr; SqDomain domain; u8 exactness; u8 closed_decided; u8 limit_kind; u8 verdict; u8 growth;
    i64 period; i64 preperiod; i64 n_ok; SqBound bound; SqStamp stamp; u32 plan; u8 status;     # status 0 ok, 1 undecided, 2 not applicable, 3 verify failed
}

$struct: SeqAccelRequest { u32 seq; u8 kind; u16 order; u8 require_proved_mode; f64 tol; u64 tc; }    # kind: SqAccelKind; serves SST rung Y9
$struct: SeqAccelReply   { u32 transformed; u8 mode; u8 valid; u8 antilimit; f64 err_estimate; u8 rigorous; u8 status; }   # mode: SqConvMode; antilimit = 1: input divergent -> Summable(method), never a sum
```

Used by the SST for: `limsup`/`liminf` in Cauchy-Hadamard, the root test and the abscissae; **monotonicity from a proved index** (Z4, Z6, Z11, 7.15 there); the **recurrence of a holonomic term** (SST rung X4: coefficients of a function defined by `P(x) f' = Q(x) f`, `want = 1`); partial-sum asymptotics and Stolz-Cesaro for `PartialSums` requests (`want = 2/3`); **acceleration** (SST Y9) through `SeqAccelRequest`, where the validity table of 7.11 decides and **`antilimit = 1` makes the SST return `Summable(method)` and keep `ConvKind` unchanged**. The sequences engine owns **sequences**; the SST owns **series, regions and summability** (the SQT never reports a series sum as `Converges` on the strength of a sequence transformation). In the other direction the SQT sends the SST a `SeriesRequest` ([SST 10.3](../series/series-shadow-tree-engine.md), `view = 0`) with `kind = FiniteSum / PartialSums / InfiniteSum / Summability / Generating` (SST enum values 14, 15, 13, 17, 20) for: the **convergence verdict and value** of the series of a sequence's terms, the **radius of convergence** of a generating function (`want = 2`), the analytic continuation / Delta-domain condition for singularity analysis (7.8), and the summation decisions (Gosper, Zeilberger, residue sums, Euler-Maclaurin) of 7.10. **Cycle guard**: SQT -> SST -> SQT on the same `request_id` is cut at depth 2.

## 10.5 Residue engine: singularities of generating functions, coefficient extraction

The SQT uses the SST's `SingularityRequest { u32 f; u32 var; f64 center_re; f64 center_im; u8 want; u16 max_count; u64 tc; }` / `SingularityReply` ([SST 10.4](../series/series-shadow-tree-engine.md)): `want = 0` the nearest singular points of a generating function sorted by distance with their type (pole of order `m` / branch point with exponent / essential), giving `rho` and `alpha` of the Darboux / transfer theorem (7.8); `want = 2` Laurent coefficients `[x**n] A(x)` in the stated annulus (the **coefficient-extraction route** `a_n = (1/(2 pi i)) integral A(x) x**(-n-1) dx`, leaf 632; the pole residues sum to the closed form of R3). Contour hypotheses (growth of `A` on the circle) are the residue engine's; the SQT supplies the *meaning* (the sequence's domain, the dominance of the nearest singularity: **uniqueness of the dominant singularity on the circle of convergence**, else the oscillating form of 7.8).

## 10.6 Partial-fractions engine: rational generating functions and summands

The SQT uses the IST's `PfRequest { u32 numer; u32 denom; u32 var; u8 field; u8 hermite_first; u8 want; }` / `PfReply` ([IST 10.2](../../calculus/integral/integral-shadow-tree-engine.md)) with `field = 1` (complex, linear factors over the splitting field), `want = 0`: the OGF `P(x)/Q(x)` of a linear recurrence is decomposed into `A/(1 - r x)**m` terms; each term contributes `A C(n + m - 1, m - 1) r**n` (the exponential-polynomial closed form, R3). The decomposition must agree with the characteristic-root route R2 (a `Certificate`); for a **rational summand** of a partial sum the decomposition is the telescoping step of the SST's ladder Y (S2 there). `status != 0` (non-factorable, degree over `pf_degree_max`) falls to R2 or R4.

## 10.7 Functional-approximation tree: Pade, Shanks, Wynn

The SQT uses the SST's `PadeRequest { u32 series; u16 m; u16 n; f64 x_re; f64 x_im; u8 want; u64 tc; }` / `PadeReply { u32 num; u32 den; f64 value_re; f64 value_im; f64 err_estimate; u8 rigorous; u8 stieltjes_verified; u8 status; }` ([SST 10.7](../series/series-shadow-tree-engine.md)). Wynn's epsilon algorithm and the Shanks transformation on `s_n` are the Pade table of the formal series `sum (s_(j+1) - s_j) x**j` (leaf 779): the SQT builds that series from the exact differences, calls the tree for the `[n + k / k]` approximant at `x = 1` (`want = 1`), and takes the value as `epsilon_(2k)**(n)`; the exact-rational Wynn table of 7.11 is the independent cross-check (`Certificate` when both exact values agree). Rigorous bracketing needs `stieltjes_verified = 1` (the SST's condition); otherwise `rigorous = 0`. Berlekamp-Massey / Hankel-Pade for guess-and-prove (7.5) is *owned here* because it concerns sequences, using the tree only for the Pade construction over `Q`.

## 10.8 Transform engines

The SQT uses the IST's `TransformRequest { u8 kind; u32 expr; u32 var; u32 tvar; IstRegion strip; u64 tc; }` / `TransformReply` ([IST 10.5](../../calculus/integral/integral-shadow-tree-engine.md); kinds 6 Z, 7 InvZ, 1/2 Fourier / inverse, 4 Mellin). **Z**: `Z{a_n}(z) = A(1/z)`; the Z engine returns the transform with its region of convergence `|z| > rho`; the SQT compares the result with the rational OGF it derived (round trip: forward Z of the closed form equals the OGF at `1/z` exactly: a `Certificate`; inverse Z by partial fractions is R3; the Z engine calls the SQT for **recurrence solving** of difference equations and for coefficient extraction in an annulus). **Mellin**: a Dirichlet generating function (leaf 41) `D(s) = sum a_n n**(-s)` and the summatory function `sum_(n<=x) a_n` by Perron's formula; asymptotics `sum phi(n) ~ 3 x**2/pi**2` through the pole of `zeta(s - 1)/zeta(s)`. **Fourier**: Poisson summation (leaf 889) and the DTFT of a sequence (leaf 838). **Laplace**: Watson's lemma behind `n!`-type integral asymptotics (leaf 877).

## 10.9 Secondary peers and the derivative-registry domains NT / COMB / SEQ

| Peer | Request | Use |
| :--- | :--- | :--- |
| Solve engine | roots of `chi(x)`, fixed points `g(x) = x`, integer roots of the leading polynomial (H5), discriminant case splits | R2, L7, 7.4 H5, 7.2 item 7 |
| Factor / expand engine | factorization of `chi(x)` over `Q(params)`, gcd of rational coefficients, hypergeometric-term ratio reduction | R2, R6, 9.4 |
| Matrix / eigen engines | companion matrix, spectral radius, Jordan form, `A**n` over `Z/m`, Markov chain eigenvalues | R4, L8, C1, ladder F |
| Number-theory service (`$std::advmath`) | primality, integer factorization (Pisano order bounds, `ord_q(10)`, `phi`, `sigma`) | C1, `Dn` terms, named arithmetic sequences |

**Interaction with the number-theory and combinatorics parts of the derivatives registry.** The derivative registry ([`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md), [`derivatives-unified.csv`](../../calculus/grad/derivatives-unified.csv)) contains domains that overlap the sequences catalog's named sequences. *Computed* from the unified registry (48058 patterns): `NT` (number theory and prime number theory, blocks `0x62..0x70`) **2937** rows, `COMB` (permutations, combinations, combinatorics, blocks `0x84..0x8C`) **1341** entries (1339 rows + 2 rules), `SEQ` (sequences and series, blocks `0x97..0x9E`) **910** rows; chapters of `SEQ` include *Pisano periods and Fibonacci entry points* (51 rows), *Fibonacci and Lucas product, addition and multiplication identities* (50), *Pell, Jacobsthal, Padovan, Perrin and tribonacci identities* (34), *Finite-Difference Calculus, Umbral Calculus and Difference Tables* (92). The registry is a **derivative** registry: its entries state the discrete or continuous derivative / difference of a named object (`Delta F_n = F_(n-1)`, `Delta H_x = 1/(x + 1)`, `d/dq` of the partition generating function, identity rows with the note "identity, not derivative"). The SQT consults it **read-only** in three roles: (1) **second source for identities** of a named sequence (an identity row of `SEQ`/`NT`/`COMB` that mentions the same sequence is an extra *oracle* for `TermsChecked`; a disagreement with the catalog is a stamp failure on whichever side is not exact-verified); (2) **discrete-difference and parameter-derivative rules** needed by 7.14 and by the real-extension monotonicity argument (the row gives `Delta` of the named object, the GST gives `d/dx` of its analytic continuation); (3) the **permanent pattern ids** (`pid`) of the matching registry rows are recorded on the plan (`peer_plan`) so that the GST can differentiate a closed-form result that was produced from a named row. The overlap by *key32* is tiny (*computed*: 6 `NT`, 1 `COMB`, 3 `SEQ` rows share the FNV-1a key of a sequence-catalog expression, because the registry states derivatives, not definitions), so the binding is by **name and by domain**, never by key; the **sequences catalog owns closed forms, generating functions, asymptotics, periods and `N_fit`**; the registry never overrides it. Names bound in both (*computed* occurrences in registry `NT`/`SEQ`/`COMB` expressions against sequence-catalog leaves): Fibonacci 91 / 11 leaves, Lucas 61 / 9, Catalan 52 / 6, Bell 40 / 7, Pell 32 / 4, Stirling 25 / 12, partition 103 / 13, totient 29 / 3, Bernoulli 46 / 5, derangement 18 / 3, harmonic 42 / 11, Collatz 4 / 4, Pisano 11 / 1.

---

# 11. INTERPROCEDURAL ANALYSIS & INCREMENTALITY

- **Summaries are queries**: `seq_summary(def_id, typed_ast_hash, sequence_tree_sha)`. A callee used as a term or as the iteration map is awaited through a `$handle` (data-flow dependency), never a barrier. SCCs are processed in dependency order; recursion iterates `depends_on_param` to a fixed point (monotone, finite lattice); a recursive definition that is a recurrence is handed to R2-R6.
- **Invalidation granularity** follows compilation-engine section 17.3: editing a function body invalidates that function's SQT, summary, plans and emitted code; editing a *signature* invalidates callers' summaries; a **Sequence Tree epoch/SHA change** (new or patched rule) invalidates exactly the SQTs that used a changed leaf (the SQT records `rule` ordinals; the patch lists retired ordinals); a **peer SHA change** (10) invalidates the plans that used that peer's rules; changing only an **initial value** invalidates the instance and plan levels of 9.3, not the structure level.
- **Cache keys** include the Sequence Tree SHA-256 and the peer SHA prefixes, so a cold and a warm build produce byte-identical plans.
- **Generics**: one SQT per instantiation (the integer width `int_width` is part of the key: `fib` over `i32` and over `i64` have different `N_fit`); definition arena entries are shared through the structure key, so N instantiations cost N small arrays, not N factorizations.
- **Stale exact results**: a plan that fell to exact evaluation records its horizon `eval_max`, tolerance and seed; changing any of them invalidates only that plan.

## 11.1 Class-level & `$ppl`-level synthesis

```
for each $cls C:
    params(C)  = union of {param-kind fields}                      # $param/$pbuf/$preg/$plist/$pdict/$pshard/$pslice/$parray
    for each $mtd m of C:
        summary(m) = build_function_summary(m, params(C))          # definitions, requests, depends_on_param, plan handles, case splits
    ClassSeqSummary(C) = { methods: summary(m), param_slots: union, closed_form_methods: those whose plan is symbolic in the params }
for each $ppl P:
    stages = P.stage_list
    for each stage with a definition or request: plan with the stage's own SQT; edges propagate domains/exactness only
```

A method whose recurrence is symbolic in `$param` fields has a closed form **piecewise in the parameters** (7.2 item 7); the class summary records the guards, so a caller that fixes `p, q` selects the case at compile time when they are constants. A class exposing `beta`, `learning_rate`, `warmup_steps`, `decay`, `momentum` fields with an update method is scanned for the state-update loops of 4.4 (EMA, Adam bias correction, schedules): the plan yields the closed form `m_t = beta**t m_0 + (1 - beta) sum beta**(t-k) x_k`, the limit and rate of the bias-correction factor (`1/(1 - beta**t) -> 1`, error `beta**t/(1 - beta**t)`), and the `t` after which it is within `tol` of 1 (`t >= ln(tol)/ln(beta)` for the first-order estimate), all exact in `beta`. Methods with accumulation loops over `$param`-dependent bounds are planned as parametric partial sums.

---

# 12. ASYNC EXECUTION MODEL

## 12.1 Task graph

| Task | Key | Depends on | Sync? |
| :--- | :--- | :--- | :--- |
| `sqt_build` | `(def_id, typed_ast_hash)` | typed AST | no |
| `sqt_match_level[h]` | `(def_id, h)` | level `h-1` | no (intra-function data-flow) |
| `sqt_analyse` | `(def_slot)` | matched definition body | no |
| `sqt_rung[k]` | `(request_id, technique, attempt)` | analysis; sub-request results | no |
| `sqt_handoff[e]` | `SqtHandoff.request_id` | the issuing rung | no (deadline-bounded) |
| `sqt_verify` | `(result_id)` | result; peer hand-offs for the oracle | no |
| `sqt_summary` | `(def_id, tree_sha)` | callee summaries (`$handle`) | no |
| `sqt_plan` | `(def_id, request, wish, policy, tol, O)` | verified results | no |
| `sqt_emit` | `(def_id, target, mcpu, features)` | plan | no |
| publish | atomic release store of the finished object into the query cache | task done | **commit point only** |

Rungs of one request may run **speculatively in parallel** (e.g. R2 characteristic roots and R3 generating-function route on a linear recurrence, whose agreement is itself the certificate; or `Table` and `ExactEval` for a `Value` wish) when the cost model gives similar expected cost; the first **verified** result wins by the deterministic tie-break of 12.6, the losers are cancelled and their partial results kept in the memo cache.

## 12.2 Synchronization inventory

| Point | Kind | Origin |
| :--- | :--- | :--- |
| Module DAG gate, symbol-table epoch commit | existing SYNC-GATEs | compilation-engine section 1.4 |
| Query-result publish | 1 atomic release store | per finished task |
| Regex automaton publish | 1 atomic release store | once per Sequence Tree SHA |
| Everything else | **none** (wait-free reads of immutable snapshots; peer replies via `$handle`) | — |

## 12.3 Ordering, lanes, backpressure

Every call carries a `$tc` coordinate; independent requests advance without global barriers. Matching lanes are `2^k` as in the regex engine; each lane owns a private regex `Cache`. Compile-side work obeys the host engines' **background budget** (<= 15% for helper lanes) and the `$rate_limiter` token bucket when the plan cache is cold. A bounded MPSC ring feeds the build lanes; when full, producers receive backpressure (`E16047` with `queue_full` detail), never unbounded growth. Hand-off tasks use their own bounded ring per peer.

## 12.4 Epoch-based reclamation

Plans are referenced by in-flight evaluations. Each evaluation pins the epoch of the plan it uses (`got_epoch++` EBR as in the GST and the container's `SeqEpochGuard`); a hot reload, REPL redefinition, Sequence Tree patch or peer SHA change publishes the **new plan immediately**, and the old one is reclaimed when no pin remains.

## 12.5 Interpreter / JIT specifics

- **Lazy planning**: the first evaluation of a request creates its summary and plan on a worker lane; the requesting routine either awaits the `$handle` or runs the **original definition** (the recursive function, the loop) while the plan compiles; it never blocks the executing routine and never presents an unverified interim result as exact. The original definition is always a valid executor (it is the oracle).
- **Tier-1 bytecode**: plans lower to register bytecode with a reserved `SEQ_*` opcode group (**PENDING CONVENTION**: the sample ISA of interpreter-engine section 3.2 lists opcodes `0x01..0x60`; this spec uses the fixed allocation of 1.3, block **`0xD0..0xDF`**): `SEQ_TERM_CLOSED` `0xD0`, `SEQ_MATPOW` `0xD1`, `SEQ_FASTDBL` `0xD2`, `SEQ_PERIOD_REDUCE` `0xD3`, `SEQ_OVERFLOW_GUARD` `0xD4`, `SEQ_DOMAIN_GUARD` `0xD5`, `SEQ_LIMIT_CERT` `0xD6`, `SEQ_GROWTH` `0xD7`, `SEQ_PARTIAL_CLOSED` `0xD8`, `SEQ_ACCEL` `0xD9`, `SEQ_AITKEN_STEP` `0xDA`, `SEQ_CYCLE_STATE` `0xDB`, `SEQ_RECUR_STEP` `0xDC`, `SEQ_MODMATPOW` `0xDD`, `SEQ_BIGINT_TERM` `0xDE`, `0xDF` reserved. The phase number and the opcode blocks of all engines are in the table of 1.3.
- **Tier-2**: stencils for `SEQ_MATPOW` / `SEQ_MODMATPOW` (small fixed `k`: unrolled `k x k` multiply, copy-and-patch), `SEQ_FASTDBL`, and `SEQ_RECUR_STEP` (the unrolled recurrence body for order <= 4).
- **Tier-3**: closed forms and kernels enter the sea-of-nodes graph, so vectorization (batch indices), LICM (hoisting `r**n` chains) and strength reduction apply; period tables are constant-folded.
- **Deopt**: a failed `SEQ_DOMAIN_GUARD` (negative index, index below `n0`) or `SEQ_OVERFLOW_GUARD` (`n > N_fit`) raises `$deopt` to Tier-1, which runs the original definition (or the bigint kernel when the type allows); the plan is re-specialized in the background.

## 12.6 Determinism

SQT node numbering is the AST id; region dense indices are assigned in post-order; sets are emitted in sorted order; regex candidate ties resolve by (priority, catalog ordinal); **speculative rung races** are decided by a fixed rule (lowest `SqTechnique` value among *verified* results, then smallest kernel size, then hash-cons id), never by completion order; point-check indices and stochastic spot-check streams come from a **deterministic PRNG seeded by (node id, plan hash)**; exact arithmetic is order independent, and floating accumulation kernels use a fixed association order (pairwise tree by index) independent of lane count. A cold build and a warm build produce identical plans (`--verify-determinism`).

---

# 13. EMISSION: VIR, BYTECODE, KERNELS & CONSUMER HANDOFF

## 13.1 What consumers receive

| Consumer | Receives | Contract |
| :--- | :--- | :--- |
| The requesting code | a function `result(params, n) -> value` (closed form, fast-doubling / matrix-power kernel, period table, certified limit record); for `Symbolic` wishes also the expression handle, characteristic polynomial and growth class | `SEQ_DOMAIN_GUARD` / `SEQ_OVERFLOW_GUARD`; domain, exactness, `n_ok` and `N_fit` are part of the returned record, not discarded |
| Limit / Series / Integral shadow trees | `SeqReply`, `SeqLimitReply`, `SeqInfoReply`, `SeqAccelReply` records | `rigorous` and status flags (10.3, 10.4) |
| Z-transform / Mellin engines | rational generating functions, recurrence solutions, coefficient asymptotics, DGF data | exactness and domain never upgraded |
| Symbolic algebra / simplifier | expression handle + domain + exactness + stamp | stamp is never upgraded |
| `$std::advmath` number-theory / combinatorics / series-approx solvers | solved definitions, kernels, periods, `N_fit` | `err_bound`, `err_is_rigorous`, seed |
| Documentation / query tooling | the technique trail (`--emit=seq-trace`) | deterministic order |

## 13.2 VIR `seq.*` group (PENDING CONVENTION)

`seq.term` (closed-form term), `seq.matpow`, `seq.fastdbl`, `seq.modmatpow`, `seq.period_reduce`, `seq.overflow_guard`, `seq.domain_guard`, `seq.limit_cert` (limit value + certificate record), `seq.growth`, `seq.partial` (closed-form partial sum), `seq.accel` (transformation step with validity flag), `seq.cycle_state`, `seq.recur_step`, `seq.bigint_term`. These are VIR proposals in the same `PENDING CONVENTION` status as the GST's `grad.*` group; value-producing ops fold under constant propagation **only** when the stamp is `Certified`, `Certificate`, `TermsChecked` over the whole requested range, or `Tabulated`.

---

# 14. PUBLIC API (`$std::tree::sequence::shadow`)

```vetra
at $env:$path::$default <- "std.tree.sequence" get { "SequenceTree", "SequenceEmitter", "RecurrenceSolver", "SeqEpochGuard", "SequenceTreeBuilder", "SeqMemoCache", "ExprDag" }
# SequenceTree, SequenceEmitter, RecurrenceSolver, SeqEpochGuard, SequenceTreeBuilder are named by the container; SeqMemoCache and ExprDag are PENDING CONVENTION (same role as SstMemoCache / ExprDag)

$struct: SqtConfig {
    $field: u32 max_region_nodes;          # safety cap, default 4_194_304
    $field: u32 inline_budget;             # callee inline threshold (VIR cost units)
    $field: u16 ladder_budget;             # rung applications per request (default 128, target)
    $field: u16 order_max;                 # largest recurrence order handled symbolically (default 64)
    $field: u16 holo_degree_max;           # largest polynomial degree of a P-recursive coefficient (default 16)
    $field: u32 eval_max;                  # exact-evaluation horizon for non-kernel definitions (default 1_000_000)
    $field: u32 cycle_max;                 # states examined by Brent / Floyd (default 16_777_216)
    $field: u32 skolem_horizon;            # bounded zero search above the decided orders (default 4096)
    $field: u16 n_terms;                   # exact terms compared by TermsChecked (default max(2k + 8, 32))
    $field: u8  n_points;                  # asymptotic point-check indices (default 12)
    $field: f64 tol_stamp;                 # point-check tolerance (default 1e-9)
    $field: u8  default_policy;            # SqPolicy for requests that do not state one
    $field: u8  strict;                    # 1 = unproved threshold / hypothesis is an error
    $field: u8  allow_exact_eval;          # exact-evaluation ladder when the symbolic ladders fail
    $field: u8  allow_unverified;          # 1 = publish Unverified results (flagged, never cached in L1)
    $field: u8  strength_reduce;           # 1 = replace recursion / loops by verified kernels (4.4)
    $field: u32 table_max;                 # largest period table emitted (default 4096)
    $field: u32 lanes_pow2;                # 2^k matching lanes
    $field: u32 max_eval_text_bytes;       # $eval text cap
}

$cls: "SqtRuleAutomaton" {                 # compiled RegexSet of transitions
    $static $method: "compile"(&SequenceTree tree, &RegexLimits limits) -> $handle[Result[$own SqtRuleAutomaton, SqtMatchError]];   # ASYNC, shared immutable
    $mtd:"candidates"($self_ref, &str flat_line) -> $list[u32];                                                                      # RegexSet.matches
    $mtd:"transition"($self_ref, u32 id) -> (u16 to_class, u32 leaf_or_state, u16 priority, u8 verify_kind);
    $mtd:"tree_sha"($self_ref) -> $arr[u8];
}

$cls: "SequencesShadowTree" {              # one per function / method instantiation
    $field: u64 $_def_id_$;
    $field: u32 $_region_nodes_$;
    $mtd:"hot"($self_ref, u32 ast_id) -> Option[SqtNodeHot];
    $mtd:"rule_of"($self_ref, u32 ast_id) -> Option[RuleRef];
    $mtd:"requests"($self_ref) -> $list[u32];
    $mtd:"definitions"($self_ref) -> $list[u32];
    $mtd:"def_of"($self_ref, u32 def_slot) -> &SqDef;
    $mtd:"domain_of"($self_ref, u32 request_node) -> &SqDomain;
    $mtd:"summary"($self_ref) -> &FunctionSeqSummary;
}

$cls: "SqtBuilder" {
    $static $method: "new"(&SequenceTree tree, &SqtRuleAutomaton automaton, SqtConfig cfg) -> SqtBuilder;
    $async $mtd:"build"($self_ref, u64 def_id, &AstArena ast, u64 tc) -> $handle[Result[SequencesShadowTree, SqtError]];       # stages A-C
    $async $mtd:"build_text"($self_ref, &str expr_text, u64 tc) -> $handle[Result[SequencesShadowTree, SqtError]];             # regex lexer path
}

$cls: "SqtPlanner" {
    $static $method: "new"(&SequenceTree tree, &SqtPeers peers) -> SqtPlanner;
    $async $mtd:"plan"($self_ref, &SequencesShadowTree sqt, u32 request_node, SqWish wish, u8 policy, f64 tol, u64 tc) -> $handle[Result[SeqPlan, SqtError]];   # stages D-E
    $async $mtd:"limit"($self_ref, &SequencesShadowTree sqt, u32 request_node, u64 tc) -> $handle[Result[SeqResult, SqtError]];                                  # ladder L only
    $async $mtd:"solve"($self_ref, &SequencesShadowTree sqt, u32 def_slot, u64 tc) -> $handle[Result[SeqResult, SqtError]];                                      # ladder R only
}

$struct: SqtPeers {                        # handles to peer-engine async services (section 10); each may be absent
    $field: $handle deriv; $field: $handle integral; $field: $handle limits; $field: $handle residue; $field: $handle series;
    $field: $handle partial_fractions; $field: $handle func_approx; $field: $handle transform;
    $field: $handle solve; $field: $handle factor_expand; $field: $handle matrix; $field: $handle number_theory;
}

$cls: "SqtEmitter" {
    $static $method: "new"(&SequenceEmitter emitter, &RecurrenceSolver solver) -> SqtEmitter;
    $async $mtd:"emit_vir"($self_ref, &SeqPlan plan, u64 tc) -> $handle[Result[$buf[u8], SqtError]];                         # seq.* VIR / .virb section
    $async $mtd:"emit_bytecode"($self_ref, &SeqPlan plan, u64 tc) -> $handle[Result[$buf[u8], SqtError]];                    # Tier-1 SEQ_* ops
    $async $mtd:"emit_kernels"($self_ref, &SeqPlan plan, u64 tc) -> $handle[Result[$arr[u32], SqtError]];                    # Tier-2/3 kernel ids (matpow, fast doubling, period table)
}

$cls: "SqtAsyncService" {                  # query-cached async front
    $static $method: "start"(&SequenceTree tree, SqtPeers peers, SqtConfig cfg) -> SqtAsyncService;
    $async $mtd:"summary"($self_ref, u64 def_id, u64 tc) -> $handle[Result[FunctionSeqSummary, SqtError]];
    $async $mtd:"plan"($self_ref, u64 def_id, u32 request_node, SqWish wish, u8 policy, f64 tol, u64 tc) -> $handle[Result[SeqPlan, SqtError]];
    $async $mtd:"eval_plan"($self_ref, &str expr_text, SqWish wish, u8 policy, f64 tol, u64 tc) -> $handle[Result[SeqPlan, SqtError]];   # $eval path, canonical-hash cached
    $async $mtd:"request"($self_ref, SeqRequest req) -> $handle[Result[SeqReply, SqtError]];                                   # called by the limit, series and Z engines (10.3, 10.4, 10.8)
    $async $mtd:"accelerate"($self_ref, SeqAccelRequest req) -> $handle[Result[SeqAccelReply, SqtError]];                      # SST rung Y9
    $async $mtd:"invalidate"(&mut self, u64 def_id, u64 tc) -> $handle[u32];                                                   # EBR-retire old plans
    $mtd:"pin"($self_ref, u64 plan_hash) -> SeqPlanGuard;                                                                       # reader pin for an in-flight evaluation
    $mtd:"stats"($self_ref) -> SqtStats;
}

$cls: "SeqPlanGuard" {                     # RAII pin of a plan version (EBR)
    $field: u64 $_plan_hash_$;
    $field: u32 $_pinned_epoch_$;
    $mtd:"plan"($self_ref) -> &SeqPlan;
}

$struct: SqtStats { u64 functions; u64 definitions; u64 requests; u64 phf_hits; u64 regex_candidates; u64 regex_verified; u64 handoffs; u64 handoff_timeouts;
                    u64 closed_forms; u64 kernels; u64 exact_eval_plans; u64 stamp_failures; u64 inconclusive_verdicts; u64 strength_reductions; u64 plan_cache_hits; u64 struct_cache_hits; }
```

---

# 15. FORMAL STATE MACHINE (`$stmac`): `sqt_request_lifecycle_fsm`

```vetra
$struct: $state_sqt_unseen        { $id: 0; u64 def_id; }
$struct: $state_sqt_detecting     { $id: 1; u32 visited; u32 total; }
$struct: $state_sqt_matching      { $id: 2; u32 level; u32 max_height; }
$struct: $state_sqt_analysing     { $id: 3; u32 definitions; u32 roots_resolved; }
$struct: $state_sqt_planning      { $id: 4; u8 rung; u16 applied; u16 budget_left; }
$struct: $state_sqt_awaiting      { $id: 5; u8 peer; u64 request_id; u64 deadline_tc; }
$struct: $state_sqt_verifying     { $id: 6; u32 result_id; u8 stamp_kind; }
$struct: $state_sqt_planned       { $id: 7; u32 n_results; u64 cost_estimate; }
$struct: $state_sqt_emitted       { $id: 8; u64 plan_hash; }
$struct: $state_sqt_stale         { $id: 9; u64 old_plan_hash; u32 pins; }
$struct: $state_sqt_failed        { $id: 10; str error_code; u32 node; }

$stmac: ($name <- "sqt_request_lifecycle_fsm"; $model <- "finite-state-machines") {
    $current_state: &$state_sqt_unseen;

    $transition: ($from <- &$state_sqt_unseen,      $to <- &$state_sqt_detecting, $guard <- (build_requested == true))        { $current_state <- &$state_sqt_detecting; }
    $transition: ($from <- &$state_sqt_detecting,   $to <- &$state_sqt_matching,  $guard <- (all_nodes_classified == true))   { $current_state <- &$state_sqt_matching; }
    $transition: ($from <- &$state_sqt_matching,    $to <- &$state_sqt_matching,  $guard <- (next_level_ready == true))       { $current_state <- &$state_sqt_matching; }
    $transition: ($from <- &$state_sqt_matching,    $to <- &$state_sqt_analysing, $guard <- (all_levels_matched == true))     { $current_state <- &$state_sqt_analysing; }
    $transition: ($from <- &$state_sqt_analysing,   $to <- &$state_sqt_planning,  $guard <- (definitions_analysed == true))   { $current_state <- &$state_sqt_planning; }
    $transition: ($from <- &$state_sqt_planning,    $to <- &$state_sqt_planning,  $guard <- (rung_reduced == true))           { $current_state <- &$state_sqt_planning; }
    $transition: ($from <- &$state_sqt_planning,    $to <- &$state_sqt_analysing, $guard <- (need_refined_definition == true)) { $current_state <- &$state_sqt_analysing; }
    $transition: ($from <- &$state_sqt_planning,    $to <- &$state_sqt_awaiting,  $guard <- (handoff_issued == true))         { $current_state <- &$state_sqt_awaiting; }
    $transition: ($from <- &$state_sqt_awaiting,    $to <- &$state_sqt_planning,  $guard <- (reply_or_deadline == true))      { $current_state <- &$state_sqt_planning; }
    $transition: ($from <- &$state_sqt_planning,    $to <- &$state_sqt_verifying, $guard <- (candidate_result == true))       { $current_state <- &$state_sqt_verifying; }
    $transition: ($from <- &$state_sqt_verifying,   $to <- &$state_sqt_planning,  $guard <- (stamp_failed == true))           { $current_state <- &$state_sqt_planning; }
    $transition: ($from <- &$state_sqt_verifying,   $to <- &$state_sqt_planned,   $guard <- (all_results_stamped == true))    { $current_state <- &$state_sqt_planned; }
    $transition: ($from <- &$state_sqt_planning,    $to <- &$state_sqt_failed,    $guard <- (ladder_exhausted == true))       { $current_state <- &$state_sqt_failed; }
    $transition: ($from <- &$state_sqt_planned,     $to <- &$state_sqt_emitted,   $guard <- (code_published == true))         { $current_state <- &$state_sqt_emitted; }
    $transition: ($from <- &$state_sqt_emitted,     $to <- &$state_sqt_stale,     $guard <- (source_rule_or_peer_changed == true)) { $current_state <- &$state_sqt_stale; }
    $transition: ($from <- &$state_sqt_stale,       $to <- &$state_sqt_detecting, $guard <- (rebuild_requested == true))      { $current_state <- &$state_sqt_detecting; }
}
```

---

# 16. ERRORS

Reused: container errors `E8205..E8212` ([`sequence-tree-container.md`](./sequence-tree-container.md) section 13: `SeqRuleNotFound` E8205, `SeqDivergentSeries` E8206, `SeqCatalogCorruptError` E8212) are *tree-lookup* errors and are carried unchanged inside `SqtErrorDetail`; regex `E9290..E9299` (carried inside `SqtMatchError`); derivative-engine `E6130..E6159` when a derivative hand-off fails. The SQT's own errors use the assigned block **`E16041..E16048`** (the integral engine owns `E16001..E16008`, the limits engine `E16011..E16018`, the residue engine `E16021..E16028`, the series engine `E16031..E16038`; no overlap); the range `E16049..E16050` is **left unused** for later SQT extensions.

> **PENDING CONVENTION**: `SqtError` -> `E16041..E16048` has no registry row yet; it must be added to `std-errors-and-exceptions-library.md` when this engine is adopted.

```vetra
@error_band("E16041..E16048")
$enum: SqtError : u16 {
    SqtNoMethod,               # E16041: ladders exhausted (or the closed form Undecided / outside the decided boundary) with exact evaluation disabled, an Opaque definition without @seq_rule, or a Collatz-type termination question
    SqtDivergent,              # E16042: a finite limit / sum was requested of a sequence proved divergent, oscillating without limit, or unbounded (ProvenNoLimit) without a summability method
    SqtVerifyFailed,           # E16043: every candidate result failed its stamp (residual not zero, term mismatch against the definition, point check beyond the bound, certificate not an identity)
    SqtOutsideDomain,          # E16044: plan evaluated outside its index domain (n below n0, negative index without extension, a residue class not covered) or beyond the overflow horizon N_fit / the cheap-form horizon n_ok in strict mode
    SqtConvergenceUnproved,    # E16045: a monotone / Stolz-Cesaro / Tauberian / interchange / acceleration hypothesis could not be established (unproved threshold, divergent input to acceleration), or an Inconclusive verdict in strict mode
    SqtTextError,              # E16046: $eval text over max_eval_text_bytes, or the regex lexer / parser rejected it (offset + snippet in detail)
    SqtBudgetExceeded,         # E16047: ladder budget, wall-time budget, order_max, holo_degree_max, eval_max, cycle_max, bigint size, ByTolerance without a bound, build-queue backpressure or region-size cap exceeded
    SqtHandoffFailed           # E16048: mandatory peer-engine hand-off failed, missed its deadline, or the peer tree SHA no longer matches the plan
}

$struct: SqtErrorDetail { u32 code; str error_id; u32 node; u8 rung; str message; }       # rung = SqTechnique where the failure occurred (255 = n/a)
$struct: SqtMatchError  { u32 code; str error_id; u32 regex_err; str pattern_snippet; str message; }   # wraps E9290..E9299
```

| Condition | Result |
| :--- | :--- |
| Symbolic wish for a non-P-recursive nonlinear recurrence with no catalog family | `E16041` (the verified recurrence and the exact kernel are still returned as `RecurrenceOnly` when exact evaluation is allowed) |
| Collatz-type "does it reach 1 for every start" | `E16041` in strict mode, otherwise `closed_decided = Undecided` plus the bounded check |
| `lim (-1)**n` requested as a finite limit; `lim n**2` requested as finite; `lim sum 1/k` as finite | `E16042` (the verdict `DoesNotExist` / `+inf` is a normal result of a *verdict* request) |
| Closed-form residual not zero, or the first-`N` terms differ from the definition | `E16043`; candidate discarded, ladder continues first |
| `fib` plan evaluated at `n = -3` (no backward extension recorded), at `n > N_fit = 92` in `i64` strict mode, or floating Binet at `n > 70` | `E16044` |
| Monotone convergence with an unproved `N0`; Aitken on a divergent sequence as a *sum*; Stolz-Cesaro without strict monotonicity of `b_n`; `lim integral f_n = integral lim f_n` without the guard | `E16045` (Aitken on a divergent sequence normally returns `Summable(Aitken)`, an error only if a convergent value is demanded) |
| `$eval` text too long / un-lexable | `E16046` |
| 128 rung applications, `order_max`, `eval_max`, `cycle_max`, or `ByTolerance` without a bound | `E16047` (exact evaluation still available where a bound exists) |
| Mandatory residue / series / Z-engine call timed out | `E16048` |

---

# 17. EXPORTS & WORKED EXAMPLES

```vetra
$export: {
    $enum:   { SqReqKind, SqDefKind, SqCoefClass, SqNodeKind, SqMatchSource, SqTechnique, SqExactness, SqDomainKind, SqLimitKind, SqVerdict, SqGrowthClass,
               SqClosedDecided, SqAccelKind, SqConvMode, SqWish, SqPolicy, SqStampKind, SqFlag, SqtError },
    $struct: { SqtNodeHot, SqtNodeCold, SqDomain, SqDef, SqBound, SqStamp, SqStep, SeqResult, SeqPlan, FunctionSeqSummary, SqtConfig, SqtStats,
               SqtHandoff, SeqLimitRequest, SeqLimitReply, SeqInfoRequest, SeqInfoReply, SeqRequest, SeqReply, SeqAccelRequest, SeqAccelReply,
               SqtErrorDetail, SqtMatchError, SqtPeers,
               $state_sqt_unseen, $state_sqt_detecting, $state_sqt_matching, $state_sqt_analysing, $state_sqt_planning, $state_sqt_awaiting,
               $state_sqt_verifying, $state_sqt_planned, $state_sqt_emitted, $state_sqt_stale, $state_sqt_failed },
    $obj:    { SqtRuleAutomaton, SequencesShadowTree, SqtBuilder, SqtPlanner, SqtEmitter, SqtAsyncService, SeqPlanGuard },
    $stmac:  { sqt_request_lifecycle_fsm }
};
```

All numbers below were **computed in pure Python** (exact `int` and `fractions` for recurrences, periods, Wynn tables and certificates, `decimal` at 60-80 digits for the Newton invariant and error ratios, IEEE doubles where a floating claim is stated); the stated closed forms agree with them to the digits shown. Node ids and leaf ordinals are those of the container (0-based). Nothing in this specification was compiled.

## 17.1 Example A — a class with `$param` fields: a recursive method, the discriminant case split, an EMA loop and the overflow horizon

```vetra
$cls: "Recur2" {
    $field: $param[i64] p;                     # a_n = p*a_(n-1) + q*a_(n-2), a_0 = 1, a_1 = a1
    $field: $param[i64] q;
    $field: $param[i64] a1;
    $field: $param[f64] beta;                  # EMA coefficient

    $fn:"term"($self_ref, i64 n) -> i64 {
        $if n == 0 { $ret 1; }
        $if n == 1 { $ret self.a1; }
        $ret self.p * self.term(n - 1) + self.q * self.term(n - 2);
    }
    $mtd:"ema"($self_ref, f64 g, i64 steps) -> f64 {
        $var: f64 m <- 0.0;
        $for i in 0..steps { m <- self.beta * m + (1.0 - self.beta) * g; }
        $ret m / (1.0 - pow(self.beta, steps));            # bias-corrected
    }
}
```

| id | node / flat line | class | technique / rule | `src` | result |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | recursion detected: `term(n - 1)`, `term(n - 2)`, bases `n = 0, 1` (`a_0 = 1`, `a_1 = a1`); **order 2**, linear, homogeneous, coefficients `$param` | `SqDef` (`Recurrence`) | 4.4 detection, purity ok, bases cover `0 .. 1` | `Structural` | `struct_key` over the body, `inst_key` with `a_0 = 1, a_1 = a1` |
| 2 | `mul/2 P X1` -> `Lc`; `mul/2 Q X2` -> `Lc`; `add/2 Lc Lc` -> `Lc` | `Lc` | rule 609 + R2, **case split** on `Delta = p**2 + 4 q` | `RegexFusion` | guards `Delta > 0`, `Delta = 0`, `Delta < 0` |
| 3 | for `(p, q, a1) = (5, -6, 4)`: `Delta = 1 > 0`, roots `2, 3`, `chi = (x - 2)(x - 3)` | — | PHF on `a_n=5*a_(n-1)-6*a_(n-2),a_0=1,a_1=4` -> **leaf 647** (`Tabulated`), then R2 independently | `PhfExact` | `a_n = 2*3**n - 2**n`, OGF `(1 - x)/((1 - 2x)(1 - 3x))` |
| 4 | for `(6, -9, 0)`: `Delta = 0`, double root 3; `a_0 = 1, a_1 = 0` | — | R2 exact repeated-root solve (confluent system); leaf 654 | `PhfExact` | `a_n = (1 - n) 3**n` |
| 5 | for `(2, -5, 2)`: `Delta = -16 < 0`, roots `1 +- 2i`, modulus `sqrt 5` | — | R2 complex pair (leaf 612) | `Structural` | `a_n = 5**(n/2) (cos(n theta) + sin(n theta)/2)`, `theta = atan2(2, 1)` |
| 6 | loop `m <- beta*m + (1 - beta)*g`: affine first-order, constant `beta` | `Lc` + forcing | 4.4 EMA recognition, R5 | `Structural` | `m_t = (1 - beta**t) g` for constant `g` (row 1233), bias-corrected `m_t/(1 - beta**t) = g` |

Numbers. **Case 3** terms `1, 4, 14, 46, 146, 454, 1394, 4246, 12866, 38854` equal `2*3**n - 2**n` for `n = 0..11`. **Certificate** (substitute into the recurrence): the residual `c(n) - 5 c(n-1) + 6 c(n-2)` has `3**(n-2)` coefficient `18 - 30 + 12 = 0` and `2**(n-2)` coefficient `-4 + 10 - 6 = 0`; with `a_0, a_1` this is a `Certificate` valid for all `n >= 0`, and `TermsChecked` agrees against the *recursive method itself* run in bigint for `n <= 40`. Domain `n >= 0`, `negative_ext = 1` (`c_k = -6` invertible over `Q`: `a_(-1) = (5 a_0 - a_1)/6 = 1/6`, an `ExactRat` value). **Overflow horizon**: `2*3**n - 2**n` fits `i64` for `n <= 39` (`8105109756282138646`), `n = 40` gives `24315329818602229826`; so the emitted `term` kernel (matrix power / closed form in `i64`) carries `SEQ_OVERFLOW_GUARD(n > 39)` falling through to the original recursion (which traps at the same index as the source semantics). **Case 4** terms `1, 0, -9, -54, -243, -972, -3645, -13122` equal `(1 - n) 3**n` (verified `n < 14`); `i64` horizon `n <= 36`. **Case 5** terms `1, 2, -1, -12, -19, 22, 139, 168`; the closed form reproduces `a_n` over `n < 20` with relative error `3e-15` (floating check of an exact `Certificate`; the exact form is over `Q(i)`); the sequence is unbounded (`max |a_n| = 1.78e6`, growth `5**(n/2)`) and `limsup/liminf` of `a_n/5**(n/2)` are `+-sqrt(1 + 1/4)`: `theta/pi` is irrational, so the cluster set is dense (7.9). **EMA** with `beta = 0.999`: the bias-correction factor `1/(1 - beta**t)` is `1000.0000, 100.4508, 10.5033, 1.5815` at `t = 1, 10, 100, 1000` (row 1232); the plan states the limit `1`, the error `beta**t/(1 - beta**t)` and does **not** replace the loop (floating accumulator, 4.4).

## 17.2 Example B — fused/composite recognition: a hand-written Newton iteration, the closed-form invariant, order of convergence

```vetra
$fn:"sqrt2_step"(f64 x) -> f64 { $ret x - (x*x - 2.0) / (2.0 * x); }          # x_n = x_(n-1) - f(x_(n-1))/f'(x_(n-1)), f = x**2 - 2
$fn:"sqrt2"(i64 n) -> f64 { $var: f64 x <- 1.0; $for i in 0..n { x <- sqrt2_step(x); } $ret x; }
```

Flat lines for the step body (`x` is the `SeqRef` `X1` of the iterated map): `pow/2 X1 C2` -> `Q`; `sub/2 Q C2` -> `Fnw1`; `mul/2 C2 X1` -> `Fnw2` (this is the symbolic derivative `2 x` of `x**2 - 2`: verify asks the GST for `d/dx (x**2 - 2)` and compares by hash-cons equality); `div/2 Fnw1 Fnw2` -> `Fnw3`; `sub/2 X1 Fnw3` -> **`K(723)`** (Babylonian / Heron square root; the Newton family leaves 715, 723). The loop is detected as an `IteratedMap` with `n` iterations.

Plan: **fixed point** `x* = sqrt 2` (solve engine), multiplier `g'(x*) = f(x*) f''(x*)/f'(x*)**2 = 0`: superattracting, order `q = 2` with `e_(n+1) ~ g''(x*)/2 e_n**2 = 1/(2 sqrt 2) e_n**2`; **closed-form invariant** (R8): `y_n = (x_n - sqrt 2)/(x_n + sqrt 2)` satisfies `y_n = y_(n-1)**2`, so `x_n = sqrt 2 (1 + y_0**(2**n))/(1 - y_0**(2**n))` over `Q(sqrt 2)`, `y_0 = (1 - sqrt 2)/(1 + sqrt 2) = -0.1715728753`, `y_1 = 0.0294372515`; Banach is not needed (the map is a contraction only near `x*`; the monotone invariant `[sqrt 2, inf)` with `g` increasing there gives monotone decrease from `n = 1`, leaf 723).

Numbers (exact rationals, 60-digit decimal): iterates `1, 3/2, 17/12, 577/408, 665857/470832`; errors `e_0 = -0.4142`, `e_1 = 0.08579`, `e_2 = 2.4531e-3`, `e_3 = 2.1239e-6`, `e_4 = 1.5949e-12`; the identity `e_(n+1) = e_n**2/(2 x_n)` holds to `1e-50`, so the ratios `e_(n+1)/e_n**2` are exactly `1/(2 x_n) = 0.5, 0.33333, 0.35294, 0.353553` (limit `1/(2 sqrt 2) = 0.3535534`); the **empirical order** `ln(e_(n+1)/e_n)/ln(e_n/e_(n-1))` is `2.2575, 1.9839, 1.99975` (cross-check only). The invariant reproduces the exact iterates `n = 1..5` to `1e-60`. Stamps: `Certificate` for the closed form (the squaring identity is verified symbolically in `Q(sqrt 2)` from the recurrence), `Certified` for `lim x_n = sqrt 2` (monotone-bounded with the proved bound `x_n >= sqrt 2`, `n >= 1`: AM-GM). The plan states the **a-priori iteration count** for a tolerance: `|x_n - sqrt 2| <= (|y_0|)**(2**n) * 2 sqrt 2/(1 - |y_0|**(2**n))`, e.g. `n = 4` gives `1.6e-12`. The runtime loop is kept (floating, 4.4); the plan supplies `n` so that `tol = 1e-12` is reached (`n = 4`).

## 17.3 Example C — equality marker, the failing-marker case, and strength reduction of exponential recursion

`$fn:"hanoi"(i64 n) -> i64 { $if n == 0 { $ret 0; } $ret hanoi(n - 1) + hanoi(n - 1) + 1; }`: the body produces `add/2 X1 =` (equality marker true: both operands are the same shift reference) and the forcing constant `1`: pattern `^add/2 X1 =$` selects the **doubling** fusion (`Lc` with the single coefficient `2`), verify confirms hash-cons equality; combined with the forcing term `1` the family is the first-order affine fusion: leaf 655 (`a_n = 2*a_(n-1) + 1, a_0 = 0 -> 2**n - 1`) is an exact PHF hit. **Failing marker**: `$fn:"fib"(i64 n) { ... $ret fib(n - 1) + fib(n - 2); }` produces `add/2 X1 X2`; the marker is false, the doubling fusion is not a candidate, the ladder runs the order-2 family: characteristic `x**2 - x - 1`, roots `phi = (1 + sqrt 5)/2`, `psi = (1 - sqrt 5)/2` (R2), Fibonacci row 44, OGF `x/(1 - x - x**2)`.

Numbers: `hanoi` terms `0, 1, 3, 7, 15, 31, 63, 127, 255, 511` equal `2**n - 1` for `n <= 20`; certificate `(2**n - 1) - 2 (2**(n-1) - 1) - 1 = 0`; domain `n >= 0`; the backward extension `a_(-1) = (a_0 - 1)/2 = -1/2` is *rational*, not integer, so `negative_ext = 1` with `exactness = ExactRat` below `n0`. **Overflow horizon**: `2**n - 1` fits `i64` for `n <= 63` (`2**63 - 1 = 9223372036854775807`), so the guard is `n > 63`. **Strength reduction**: the naive recursion `fib(n)` makes `2 F(n + 1) - 1` calls (leaf 694): `2692537` calls for `n = 30` (`C(n) = C(n-1) + C(n-2) + 1`, `C(0) = C(1) = 1`; checked `2*F(31) - 1`), while the plan's fast-doubling kernel does `5` doubling steps for `n = 30` (three multiplications each) and `10` for `n = 1000` (`F(1000)` has 209 digits, equal to the iterated sum). The replacement is guarded by `n >= 0` (negative `n` recurses forever in the source: the guard keeps the original's behaviour) and `n <= 92` in `i64` (`F(92) = 7540113804746346429`; `F(93)` overflows `i64`, fits `u64`, 7.15), falling through to the source otherwise; verified by `TermsChecked` against the recursive source for `n <= 40`.

## 17.4 Example D — `$eval` text through the regex lexer: an order-3 recurrence with a triple root, a generating function and a divide-and-conquer bound

```vetra
$async $fn:"repl_seq"(&SqtAsyncService svc, u64 tc) -> Result[SeqPlan, SqtError] {
    $var: $handle[Result[SeqPlan, SqtError]] h <- svc.eval_plan("a_n = 3*a_(n-1) - 3*a_(n-2) + a_(n-3), a_0 = 0, a_1 = 1, a_2 = 4", SqWish::Both, SqPolicy::Exact, 1.0e-12, tc);
    $ret $await h;                                  # lex -> parse -> match -> ladder R -> verify, cached by canonical token hash
}
```

Tokens: `a IDENT`, `_ OP`, `n IDENT`, `= OP`, `3 NUMBER`, `* OP`, `a IDENT`, `_ OP`, `( OP`, `n IDENT`, `- OP`, `1 NUMBER`, `) OP`, ..., `, OP`, `a_0 = 0` ... The Pratt parser yields a `Recurrence` definition (order 3, initial values `0, 1, 4`) and a `Recurrence` request. **PHF hit** on the canonical text: leaf **653** (`triple root 1: a_n = n**2`). The independent **R2 route**: `chi(x) = (x - 1)**3` (exact factorization, multiplicity 3), `a_n = A + B n + C n**2` with `A = 0`, `A + B + C = 1`, `A + 2B + 4C = 4` giving `B = 0`, `C = 1`: `a_n = n**2`; the Casoratian of `{1, n, n**2}` is `2 != 0` (independence), the residual `n**2 - 3 (n-1)**2 + 3 (n-2)**2 - (n-3)**2 = 0` identically: stamp `Certificate`; terms `0, 1, 4, 9, 16, 25, 36, 49, 64, 81` (leaf 653's list) equal `n**2` and the verifier compares them (`TermsChecked` over the catalog's own term list). **Generating function** (R3): OGF `x (1 + x)/(1 - x)**3` (coefficients `0, 1, 4, 9, ..., 81` verified to `x**9`), with the PF engine decomposition `x (1 + x)/(1 - x)**3 = 2/(1 - x)**3 - 3/(1 - x)**2 + 1/(1 - x)` whose coefficients `2 C(n + 2, 2) - 3 (n + 1) + 1 = n**2` agree with the characteristic-root route (two routes agree: `Certificate`); Z-transform `z (z + 1)/(z - 1)**3` (round-trip with the Z engine). Class `Lc` with all roots of modulus 1: growth class `Poly` (degree 2), `Stability` fails (leaf 619: roots on the unit circle: bounded only for `m = 1` multiplicity), `a_n -> +inf` (`PlusInf`, certificate: closed form `n**2`). Domain `n >= 0` (`negative_ext = 1`: `a_(-1) = 1`, `a_(-2) = 4` by the symmetric polynomial).

Second text: `"T(n) = 2*T(n/2) + n, T(1) = 1"`: flat lines `div/2 N C2` -> `Xh2`; `mul/2 C2 Xh2` -> `Fdc`; `add/2 Fdc N` -> **Master theorem** family: `a = 2`, `b = 2`, `f(n) = n`, `log_b a = 1`, `f = Theta(n**(log_b a) (log n)**0)`: **case 2** (leaf 684): `T(n) = Theta(n log n)`; the **exact** form on `n = 2**k` by unrolling is `T(2**k) = 2**k (k + 1) = n log_2 n + n` (`1, 4, 12, 32, 80, 192, ...`; verified for `k <= 11`), domain `Subseq` (`n = 2**k`), extended to all `n` as `Theta` by the proved monotonicity of `T`; result `exactness = Asymptotic` for general `n`, `ExactInt` on the subsequence.

## 17.5 Example E — limits and asymptotics: Stolz-Cesaro with the converse-failure guard, singularity analysis, `limsup`

`$fn:"ratio"(i64 n) -> f64 { $ret harmonic(n) / ln(f64(n)); }` with a `Limit` request. Ladder L: L1 no row; L2 growth: `H_n` is the partial sum of `1/k`, `ln n` increasing unbounded; **L5 Stolz-Cesaro** (`inf/inf`, leaf 128): `b_n = ln n` is strictly increasing to `+inf` (proved by the sign of `Delta b_n = ln(1 + 1/n) > 0`), the quotient of differences `(1/(n+1))/ln(1 + 1/n)` has limit `1` (the LST on the real extension: `1/((x + 1) ln(1 + 1/x)) -> 1`), so `H_n/ln n -> 1`: verdict `Finite`, certificate = theorem + proved hypotheses, stamp `Certified`. Numbers: the quotient of differences `0.9538235, 0.9995004, 0.9999950` and the ratio `H_n/ln n = 1.27203, 1.08363, 1.05014` at `n = 10, 10**3, 10**5` (slow, `~ 1 + gamma/ln n`): the numeric trail is **not** the proof and the sample is not used to decide. **Converse failure** (leaf 130): `a_n = n + (-1)**n`, `b_n = n`: Stolz applies to nothing here (the quotient of differences `1 + 2 (-1)**(n+1)` alternates `3, -1, 3, -1`: no limit) and the rung returns `Pass` for this route without concluding DNE; L2/L10 give `a_n/b_n = 1 + (-1)**n/n -> 1` by squeeze: `Finite`, `1`.

**Asymptotics with the expansion**: `H_n = ln n + gamma + 1/(2n) - 1/(12 n**2) + ...` (row; Euler-Maclaurin, leaf 874 with the constant-sign remainder of the SST): at `n = 1000`, `H_1000 = 7.485470860550345` and the three-term expansion `7.485470860550336` agree to `8.9e-15`; stamp `Certified` for the bound (the remainder is the first omitted term `1/(120 n**4) = 8.3e-15` under the constant-sign condition of the SST) and the double-precision comparison agrees to the same order.

**Singularity analysis** `a_n = C(2n, n)/(n + 1)`, request `Asymptotic`: the OGF `(1 - sqrt(1 - 4x))/(2x)` is algebraic; the residue engine (10.5) reports the nearest singularity `x = 1/4` of type branch point with exponent `1/2`; Delta-analyticity and uniqueness on `|x| = 1/4` come from the series/residue hand-offs; transfer gives `a_n ~ 4**n/(sqrt(pi) n**(3/2))` (row 48); exact/asymptotic ratio `0.89780, 0.98886, 0.99888` at `n = 10, 100, 1000` against the predicted `1 - 9/(8n)`: `0.8875, 0.98875, 0.998875`; stamp `PointChecked` (12 geometric indices) with the row `Tabulated`, `exactness = Asymptotic`, constant `1/sqrt(pi)`, `n_from = 1`. Growth class `Exp` (rate `4`), `limsup a_n**(1/n) = 4`.

**`limsup`** `a_n = cos(n)`: `limsup`/`liminf` request; `theta = 1`, `1/pi` irrational, so the values are dense in `[-1, 1]` (Weyl, leaf 43): `limsup = 1`, `liminf = -1`, `DoesNotExist` (`ProvenNoLimit`, witness subsequences with `cos(n) > 1 - eps` and `< -1 + eps` infinitely often); `max/min` of `cos(n)` over `n <= 2*10**5` are `0.9999999998`, `-0.99999999994` (consistency only).

## 17.6 Example F — transformation and acceleration with validity: Aitken, Wynn, Euler, Richardson, the failure case and the antilimit

`$fn:"altharm"(i64 n) -> f64 { ... partial sums s_n = sum_(k<=n) (-1)**k/(k + 1) ... }`, request `Accelerate(Aitken)` with `require_proved_mode = 1`. Mode classification **proved** from the definition: the differences alternate and `|r_n| = (k + 1)/(k + 2) -> 1` with sign `-1`: ratio of successive differences `-> -1` (alternating, **not** linear with `|r| < 1`), so Aitken's hypothesis (leaf 772) is not met in the asymptotic sense; for finite `n` it still works as an estimator, so the plan labels the mode `Alternating` and ranks **Euler transform (T4)** first, Aitken second. **Euler transform** of `ln 2 = sum (-1)**n/(n + 1)` (leaf 811): `Delta**n a_0 = (-1)**n/(n + 1)` for `a_n = 1/(n + 1)` (verified), transformed series `sum 1/((n + 1) 2**(n + 1))`; 15 terms give `0.6931453746` (error `-1.8e-6`), 20 terms error `-4.4e-8`, against `s_11 = 0.6532106782` (error `-4.0e-2`). **Aitken** (T1) at `n = 9`: `0.6930657507` (error `-8.1e-5`); at `n = 8`, `n = 10` errors `+1.07e-4`, `+6.3e-5` (sign alternates with `n`: an estimator, not monotone). **Leibniz** `pi/4`: `s_11 = 0.7646006915` (error `-2.08e-2`), Aitken `n = 9`: `0.7853516796` (`-4.6e-5`), twice-iterated at `n = 7`: `0.7853977157` (`-4.5e-7`), **Wynn** `epsilon_8` of `s_3 .. s_11` in exact rationals `0.7853981601` (`-3.3e-9`; the Pade route through the functional-approximation tree gives the same `[4/4]` value, `Certificate` when equal). **Exactness**: `s_n = 2(1 - 2**(-n))` gives `2` for every window (Shanks `e_1` annihilates one exponential). **Failure case** (leaf 773): `s_n = sum_(k<=n) 1/k**2` converges logarithmically (`r_n -> 1`): at `n = 40` the error `-2.469e-2` becomes `-1.205e-2`, ratio `0.488`, i.e. Aitken halves the error (hypothesis of leaf 772 false); the plan selects **Richardson** (T3) with the *proved* scale `s_n = pi**2/6 - 1/n + 1/(2 n**2) - ...` (Euler-Maclaurin, leaf 874): `R(n) = 2 s_(2n) - s_n` gives `1.642558757, 1.644324682, 1.644779770` at `n = 10, 20, 40` against `pi**2/6 = 1.644934067` (errors `-2.4e-3, -6.1e-4, -1.5e-4`: `O(1/n**2)`, as stated). **Antilimit**: `s_n = 2**(n+1) - 1` (partial sums of `1 + 2 + 4 + ...`, divergent): Aitken in exact rationals returns `-1` for every window; since the proved verdict is `Diverges`, the result is `Summable(Aitken)`, `antilimit = 1`, and a request for a finite *sum* raises `E16045`/`E16042`, never the number `-1` as a limit.

## 17.7 Example G — cycles, periodicity, bounded verification and the cheap-form horizon

**Pisano periods** (request `Period` on `a_n = a_(n-1) + a_(n-2)` modulo `m`): the last coefficient is `1` (invertible), so the state sequence is purely periodic with `mu = 0` and the period is the order of the companion matrix `[[1, 1], [1, 0]]` in `GL_2(Z/m)` (7.12 C1). For `m = 10`: `10 = 2 * 5`, `pi(2) = 3`, `pi(5) = 20`, `lcm = 60`; for `m = 50`: `300`; `m = 250`: `1500`. Scan oracle for `m <= 200`: every `pi(m) <= 6m`; equality at `m = 10, 50` (so `m = 2` with `pi(2) = 3 != 12` shows the catalog sentence "equality iff `m = 2*5**k`" needs `k >= 1`; recorded as a side condition on the oracle row 680, `TermsChecked` over `m <= 200` plus `pi(250) = 1500`); the reduction `F(n) mod 10 = T[n mod 60]` with a 60-entry table `0, 1, 1, 2, 3, 5, 8, 3, 1, 4, 5, 9, ...` (checked over two periods) is emitted by `SEQ_PERIOD_REDUCE`.

**Linear congruential generator** `x -> (5 x + 3) mod 16`: Hull-Dobell holds (`gcd(3, 16) = 1`, `4 | 5 - 1`, `2 | 5 - 1`): full period 16, orbit `0, 3, 2, 13, 4, 7, 6, 1, 8, 11, 10, 5, 12, 15, 14, 9, 0`, `closed_decided = ClosedForm`, `exactness = ExactInt`; `x -> (5 x + 4) mod 16` violates `gcd(4, 16) = 1` and Brent returns `mu = 0, lambda = 4`; the criterion matches an exhaustive scan for all `(a, c)` and `m in {9, 10, 12, 16}`. **Collatz-type map** (leaf 740, row 63): no cycle/termination decision: the plan returns the **bounded verification** `n = 27` reaches 1 in 111 steps, and among `n <= 10**4` the longest orbit is `n = 6171` (261 steps), stamp `TermsChecked` on `n <= 10**4`, general claim `Undecided` (`E16041` in strict mode).

**Overflow and the cheap-form horizon**: request `Term` on `fib` with `i64`: `N_fit = 92` (`F(92) = 7540113804746346429`, `F(93) = 12200160415121876738 > 2**63 - 1`, fits `u64`; `F(94)` does not); the planner's `n_ok` for a floating Binet `round(phi**n/sqrt 5)` is `70` (first failure at `n = 71`: `308061521170130` instead of `308061521170129`), so an integer-typed request uses fast doubling (exact) and a floating Binet is emitted only for a `Value` wish, `exactness = Float`, `n_ok = 70`, `err_is_rigorous = 0`.

## 17.8 Example H — the holonomic boundary, guess-and-prove, a Mobius recurrence and an Akra-Bazzi row

**Derangements** `D_n = (n - 1)(D_(n-1) + D_(n-2)), D_0 = 1, D_1 = 0` (leaf 673): class `Lp` (polynomial coefficients of degree 1), P-recursive of order 2. H2 (Petkovsek `Hyper`) returns the hypergeometric solution `n!` (the identity `n! = (n - 1)((n - 1)! + (n - 2)!)` holds for `n = 2..24`); H3 factors it out and solves the first-order remainder `D_n = n D_(n-1) + (-1)**n` by the summation-factor formula: `D_n = n! sum_(k=0..n) (-1)**k/k!` (a **d'Alembertian** solution): `closed_decided = ClosedForm`; terms `1, 0, 1, 2, 9, 44, 265, 1854, 14833, 133496` (leaf's list), both recurrences agree for `n <= 20`, and `D_n = round(n!/e)` for `n = 1..17` (domain `n >= 1`, proved by the alternating tail `< 1/(n + 1) <= 1/2`; `n = 0` is an exception). `D_n` itself is **not hypergeometric** (`NoneInClass` for H2: `n!` is the only hypergeometric solution up to scale and `D_n` is not a multiple of it); the planner does not report "no closed form". **Catalan** `a_n = (4n - 2) a_(n-1)/(n + 1)`: first-order hypergeometric (R5), `C(2n, n)/(n + 1)`; its constant-coefficient linear complexity is maximal (Berlekamp-Massey on 24 terms returns order 12 = `N/2`, no constant-coefficient recurrence of lower order: advisory only, since the proof of non-C-finiteness is the singularity at `1/4` of algebraic type, i.e. `a_n` is not an exponential polynomial because of the `n**(-3/2)` factor, 7.8).

**Guess-and-prove**: Berlekamp-Massey over `Q` on the first 12 Fibonacci terms returns order 2 with `1 - x - x**2`: a *candidate*; it is promoted only when the definition `fib(n - 1) + fib(n - 2)` is available (induction certificate) or when a P-recursive equality (H5) holds; on the first 12 Sylvester numbers `2, 3, 7, 43, 1807, ...` it returns order 6 = `N/2` (no short recurrence in the data): no plan result is derived either way (the Sylvester closed form comes from the invariant of 7.5: `1/(a_n - 1) - 1/(a_(n+1) - 1) = 1/a_n`, verified exactly, and `sum_(k<8) 1/a_k = 1 - 1/(a_8 - 1)`).

**Mobius** `a_(n+1) = 1/(1 + a_n), a_0 = 1` (leaf 235): matrix `[[0, 1], [1, 1]]`, `a_n = F(n+1)/F(n+2)` (exact rationals, `n < 25`), fixed point `(sqrt 5 - 1)/2 = 0.6180339887` with error ratio `-0.381966004` approaching `-0.381966011`: verdict `Finite` (certificate: the closed form's limit, `F(n+1)/F(n+2) -> 1/phi`; Poincare-Perron on `F`). **Akra-Bazzi** `T(n) = T(n/3) + T(2n/3) + n`: `p = 1` (`1/3 + 2/3 = 1`), `T = Theta(n log n)` (row 755), `Asymptotic`.

---

# 18. REFERENCE ADDENDUM

## 18.1 Complexity & contract matrix

| Operation | Complexity | Memory | Concurrency | Errors |
| :--- | :--- | :--- | :--- | :--- |
| Stage A detect (iterative post-order) | `O(nodes)` | `O(depth)` stack + region arrays | per function | `E16047` (region cap) |
| Stage B match | `O(region)` PHF probes + `O(F)` regex lines (`F` = fusion-trigger nodes), levelized | automaton shared, per-lane regex `Cache` | lane-parallel per level | `E16041`, `SqtMatchError` |
| Stage C analyse (factor `chi`, roots, growth, domain, `N_fit`) | factorization + `O(k**3)` exact linear algebra + `O(terms)` bigint evaluation to the first overflow | definition arena | per definition | `E16047` (`order_max`) |
| Ladder R | `O(ladder_budget)` rung applications; R2 `O(k**3)`, R4 `O(k**3 log n)` (`O(k**2 log n)` Cayley-Hamilton) | memo DAG | tasks per request, speculative races | `E16041`, `E16047`, `E16048` |
| Ladders L / S / T / C / F | per rung as 7.6-7.13; each L verdict test at most once | memo DAG | tasks per request | `E16042`, `E16045` |
| Stage E verify | symbolic residual in `Q(roots)[n]` + `N` exact terms + `k` initial values | stamp record | per result | `E16043` |
| Stage F emit | `O(program bytes)` | code cache | per function/target | — |
| `$eval` path | `O(N)` lex + parse + above | text cap | per request, canonical-hash cached | `E16046` |
| Plan lookup (warm) | `O(1)` hash | — | wait-free | — |

## 18.2 Parity map

| Capability | SymPy `rsolve` / `limit_seq` | Maxima `solve_rec` / `sum` | Mathematica `RSolve` / `FindSequenceFunction` / `SequenceLimit` | Maple `rsolve` / `gfun` | OEIS / guessers | **Vetra SQT** |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Constant-coefficient recurrences | yes, root finding heuristics | yes | yes | yes | n/a | **exact roots, exact repeated-root handling, case split on parameters, induction certificate (7.2, 8.4)** |
| P-recursive / hypergeometric | partial | partial | `RSolve` hypergeometric / d'Alembertian classes | `gfun`, `rsolve` (Petkovsek) | n/a | **stated boundary H1-H6, `RecurrenceOnly` instead of "no closed form" (7.4)** |
| Guessing a recurrence from terms | none | none | `FindSequenceFunction` | `gfun:-listtorec` | the whole point | **candidate only; promoted by proof or construction (7.5)** |
| Limit of a sequence | `limit_seq` (heuristic) | `limit` | `SequenceLimit` (numeric extrapolation) | `limit` | n/a | **certificate (majorant, monotone-bounded, theorem + hypotheses); numeric never decides (7.6)** |
| Asymptotics of coefficients | none | none | `AsymptoticSolve`/`SeriesCoefficient` partial | `gfun`/`equivalent` | n/a | **Poincare-Perron, Birkhoff-Trjitzinsky shape, transfer with hypotheses via residue/series (7.8)** |
| Cycle / period detection | none | none | `FindSequenceFunction` on periodic only | none | n/a | **exact Pisano order, Hull-Dobell, Brent with a state cap; undecided Collatz labelled (7.12)** |
| Integer overflow / exactness | n/a (Python bigint) | n/a | n/a | n/a | n/a | **`N_fit`, `n_ok`, exactness grade, guarded strength reduction (7.15, 4.4)** |
| Acceleration with validity | none | none | `NSum` methods, `SequenceLimit` | none | n/a | **validity table, mode classification, antilimit never a sum (7.11)** |
| Compile-time planning / caching | none | none | none | none | none | **phase 5.11, structure/instance plan cache, EBR plans (9.3, 12.4)** |
| Peer engines | partly internal | partly internal | partly internal | partly internal | none | **typed async hand-offs (10)** |

## 18.3 Edge cases & invariants

1. **Regex never decides alone**: a candidate is always verified structurally; false positives are impossible by construction, false negatives only cost fusion (the node still reaches rungs R2/R4 by structure).
2. **Non-regular constraints** (constant coefficients, distinct literal shifts, `b >= 2`, hypergeometric ratio, `f'` is the derivative of `f`, base-case coverage) are checked in *verify*, not encoded as back-references.
3. **A closed form always travels with its domain** (`n0`, exceptions, negative extension); `drop_domain()` is explicit and recorded.
4. **A fitted recurrence is a conjecture**; only proof or construction promotes it (7.5).
5. **Numeric limits never decide**: a plateau, a ratio at `n = 10**6`, an extrapolation: flagged estimates only (L11).
6. **`Inconclusive` is not `Diverges`**; only a proved witness earns `ProvenNoLimit`.
7. **Stolz-Cesaro never concludes DNE** from a non-existent quotient of differences (converse failure, leaf 130).
8. **Transfer from the real extension goes one way**; it is not used for `Arithmetic` terms or closed forms with negative/complex roots.
9. **Acceleration of a divergent sequence returns an antilimit** (`Summable`), never a sum (Aitken on `2**(n+1) - 1` gives `-1`).
10. **Aitken's hypothesis fails for logarithmic convergence**; the mode is classified before the method is chosen.
11. **Floating Binet is exact only to `n_ok = 70`** in doubles; integer requests use exact kernels; the horizon is computed, never assumed.
12. **Strength reduction is guarded** by the domain and by `N_fit` and keeps the source as fallback; **floating accumulators are never replaced** by closed forms.
13. **Gosper-type "no" is not "no closed form"** (`H_n`, `D_n` is not hypergeometric but d'Alembertian): `NoneInClass` names the class.
14. **Undecidable / open questions are labelled** (Collatz termination, Skolem beyond the implemented orders): bounded verification with its range, never a conclusion.
15. **Peer unavailable**: the engine degrades (skips that rung); plans stay correct, only fewer closed forms/limits are found.
16. **Hot reload / REPL redefinition** publishes a new plan and retires the old one by EBR; running evaluations are unaffected.
17. **Parameters create case splits**, not closed forms valid for one value (`Delta = p**2 + 4 q`).
18. **Catalog sentences are oracles with side conditions**: the verifier records a side condition when a stated equivalence fails at a boundary case (Pisano `m = 2`).

## 18.4 Test & benchmark plan

| Test | Assertion |
| :--- | :--- |
| **Catalog oracle round trip** | for every row with an explicit term list (141) the plan for its definition reproduces the listed terms exactly (bigint); failures block the Sequence Tree build |
| **Catalog coverage** | every flat-matchable row (403) and structural rule (482) has a generated test definition that resolves to that leaf; every name-shaped row (370) resolves through `name-*` or the binding table |
| **Recurrence solver** | randomized constant-coefficient recurrences (orders 1-8, repeated and complex roots, parameters): the closed form passes the symbolic residual and agrees with exact evaluation to `n = 200`; the R2 (roots) and R3 (partial fractions) routes agree; the Casoratian is non-zero |
| **Holonomic boundary** | Petkovsek finds every hypergeometric solution of a generated set (Catalan, factorial, derangement `n!`); d'Alembertian reduction reproduces `D_n`; closure constructions match brute-force `n <= 100` |
| **Limit ladder** | each rung decides its catalog example (P04.C03 88 rows, P09.C03 26 rows); `--verify-tests` never contradicts; Stolz-Cesaro converse case returns `Pass`, not DNE; unproved `N0` returns `Inconclusive` |
| **Iteration** | order and rate of Newton/secant/Halley/Steffensen/Banach examples match the rules; the Babylonian invariant reproduces exact iterates |
| **Asymptotics** | Poincare-Perron / transfer results agree with high-precision exact `a_n` at geometric indices; `rigorous` is set only for proved thresholds |
| **Acceleration** | rows 808-815 reproduced; Aitken exact on `L + c r**n`; logarithmic input selects Richardson; divergent input yields `antilimit` |
| **Cycles** | Pisano orders by the order-finding method equal the scan for all `m <= 400`; Hull-Dobell equals exhaustive scans; Brent equals brute-force `(mu, lambda)`; Collatz is never decided |
| **Exactness guards** | `N_fit` for `i32`/`i64`/`u64` equals the first overflowing index of the original recursion (checked by running the source with checked arithmetic); floating Binet `n_ok = 70` reproduced |
| **Strength reduction** | replaced recursion/loop equals the source for `n <= 60` on every type, traps at the same index, and negative `n` behaves as the source |
| **Function / stochastic sequences** | catalog rows P13.C02 (44) decided correctly (pointwise vs uniform, escaping mass refused); Markov `pi_n = pi_0 P**n` exact; statistical results carry their mode |
| **Hand-offs** | each peer request/reply round trip is deterministic; the SST views (`SeqLimitRequest`, `SeqInfoRequest`) and the LST/IST view reproduce the sibling documents' examples; a missed deadline skips an optional rung and raises `E16048` for a mandatory one; a peer SHA change invalidates exactly the dependent plans |
| **Regex determinism / untrusted text** | match results identical across lane counts and chunking; adversarial `$eval` strings terminate linearly and hit limits cleanly |
| **Async ordering** | results independent of task completion order; speculative rung races resolve by the fixed rule of 12.6 |
| **Incrementality** | editing one function invalidates only its SQT/summary/plan/code; changing only an initial value reuses the structure cache; a rule patch invalidates only dependents |
| **Latency (target)** | warm plan lookup `O(1)`; first-use planning off the executing routine; `$eval` repeats hit the canonical-hash cache; per-request planning wall budget 5 ms (target, not measured) |

## 18.5 Cross-links

- Compilation engine: [`compilation-engine.md`](../../../engines/compilation-engine.md) (phase map section 1.4, AST section 2.2, VIR section 3, queries section 17)
- Interpreter/JIT: [`interpreter-engine.md`](../../../engines/interpreter-engine.md) (bytecode section 3, JIT tiers section 4)
- Regex engine: [`regex-parser-engine.md`](../../../engines/regex-parser-engine.md) (`RegexSet`, API, errors, ReDoS fallback); dialect: [`regex-rules.md`](../../../others/regex-rules.md), [`std-regex-library.md`](../../../std/core/std-regex-library.md)
- Rule catalog and container: [`sequences.md`](./sequences.md), [`sequence-tree-container.md`](./sequence-tree-container.md)
- Model documents and derivative companions: [`gradient-shadow-tree-engine.md`](../../calculus/grad/gradient-shadow-tree-engine.md), [`derivatives-regex.md`](../../calculus/grad/derivatives-regex.md), [`derivatives-id-map.md`](../../calculus/grad/derivatives-id-map.md), [`derivatives-unified.csv`](../../calculus/grad/derivatives-unified.csv); finished engines used as models: [`integral-shadow-tree-engine.md`](../../calculus/integral/integral-shadow-tree-engine.md), [`series-shadow-tree-engine.md`](../series/series-shadow-tree-engine.md), [`limits-shadow-tree-engine.md`](../../calculus/limits/limits-shadow-tree-engine.md)
- Peer catalogs: [`series.md`](../series/series.md), [`partial-fractions.md`](../partial-fractions/partial-fractions.md), [`functional-approx.md`](../functional-approx/functional-approx.md), [`residues.md`](../../calculus/residues/residues.md), [`limits.md`](../../calculus/limits/limits.md), [`integrals.md`](../../calculus/integral/integrals.md), [`z-transforms.md`](../../transforms/z-tranform/z-transforms.md), [`mellin-transforms.md`](../../transforms/mellin-transform/mellin-transforms.md), [`fourier-transforms.md`](../../transforms/fourier/fourier-transforms.md), [`laplace-transforms.md`](../../transforms/laplacian/laplace-transforms.md), [`hankel-transforms.md`](../../transforms/hankel-transform/hankel-transforms.md)
- Peer shadow-tree engines: see the table of section 10

## 18.6 Open items

1. **Request spelling** (`rsolve`, `$seq`, `$rec`, `sum_(...)`) and the attribute spelling `@seq_rule` are not in the convention documents (PENDING CONVENTION).
2. **Error registry row** for `E16041..E16048`, the **opcode range** `0xD0..0xDF` and the **phase number 5.11** have no registry entry; they follow the fixed allocation table of 1.3 shared by all adv-math-calc engines.
3. **Permanent id map** (`sequences-id-map.md`, `sequences-regex*.csv`) is specified (6.8) but not generated.
4. **Class heuristic**: the `rconv/lrs/clrs/...` split of 5.4 is textual; the flat/name split (403/370) is a spelling heuristic; the term-list and domain-annotation counts (141, 58) are keyword counts.
5. **Reconciliation with the SST**: the three SST layouts are adopted unchanged (10.4); the SST should replace its "PENDING CONVENTION until the sequences engine is adopted" notes by a link to this section, and decide whether `SeqAccelRequest` (rung Y9) is accepted as the owner of acceleration.
6. **Decision scope**: the decided boundary of the recurrence ladder is H1-H6 (7.4); Liouvillian solutions (Hendriks-Singer), Galois-type decisions and D-finite closure beyond the implemented constructions are out of scope; the Skolem decision is implemented for order <= 2 only (7.12), the literature's order-4 decisions are not specified; the positivity problem only on the dominant-root class.
7. **Connection constants** of Birkhoff-Trjitzinsky asymptotics (7.4 H6) are enclosures with `rigorous = 0` unless a catalog row gives them; a rigorous connection-coefficient method is not specified.
8. **Stochastic sequences** carry statements, not proofs: the almost-sure/in-law theorems are catalog rules with hypotheses checked on exact moment recurrences only where those are computable; general martingale conditions fall to `Inconclusive`.
9. **Hull-Dobell** and the Pisano order-finding bounds are added from the literature and are not catalog rows; they are guarded by the scan oracle but need catalog entries to be `Tabulated`.
10. **Budgets and spot-check parameters** (`order_max`, `holo_degree_max`, `eval_max`, `cycle_max`, `skolem_horizon`, `n_terms`, `n_points`) are design targets to be tuned by the benchmark plan.
11. **Multi-index sequences** (triangles `S(n, k)`, `C(n, k)`) are matched by name and given an exact DP kernel; bivariate generating-function solving beyond the catalog rows is not specified.

---

# 19. GENERATION RECORD (*computed*)

| Item | Value |
| :--- | :--- |
| Catalog source | `sequences.md`, 1435 lines, SHA-256 `f96b9837dce1e703e2265933eec403fcd5054016e88730ca6fae5db53473b5e3` (equal to the container's coverage proof, recomputed) |
| Container | `sequence-tree-container.md`, SHA-256 `c08d5a7e502ff31bbecd510f9c60c84845266fbb01584e591845b400e61490f7` |
| Catalog leaves | 1255 (773 rows + 482 rules), 30 chapters in 16 parts, 49 groups |
| Rule classes (section 5.4) | rconv 82, rdef 30, rrec 45, rdc 21, rfix 40, racc 39, rdif 26, rasy 25, rfun 45, rsto 53, rq 22, rml 54 (sum 482) |
| Row classes (section 5.4) | expl 54, cnth 42, asx 42, clrs 41, szeta 39, lrs 35, recd 34, sgeo 33, qid 33, ccmb 30, dcr 26, dif 26, mlx 24, comb 22, fpow 21, fbin 21, fun 21, sbin 19, clsm 18, spi 18, dyn 17, ftel 16, fgeo 14, fpw 14, ftrg 13, rw 13, sfou 12, acx 11, mc 11, erg 11, ffib 10, flp 9, fhar 8, seul 8, mg 7 (35 classes, sum 773) |
| Row shapes | flat-matchable 403, name/description-shaped 370 (sum 773); rules name-shaped 480 of 482; rows with an explicit initial-term list 141 (P07.C01 111, P08.C02 29, P15.C02 1); leaves with an index-domain annotation 58; rows written as recurrence definitions 89; rows with `~` asymptotics 90, OGF 61, EGF 15, DGF 10 |
| Key32 | FNV-1a of the whitespace-free expression text reproduces the container's keys for all 1255 leaves (0 mismatches); 1242 distinct keys, 11 keys shared by 24 leaves |
| `RegexSet` capacity check | 403 flat-matchable leaves vs `max_set_patterns` 4096 -> 1 shard; 370 name-shaped leaves use `name-*` patterns only; 482 rules dispatched structurally |
| Permanent-id plan | 30 blocks `0x00..0x1D` (one per chapter), 226 blocks free (`0x1E..0xFF`) |
| Derivative registry (`derivatives-unified.csv`, 48058 rows) | `NT` 2937, `COMB` 1341 (1339 rows + 2 rules), `SEQ` 910; key32 overlap with the sequence catalog: 6 / 1 / 3 rows |
| Parser | `regen.parse` helper (read-only import); classification script in the author's scratch folder, not shipped |
| Numeric checks | pure Python 3 (`fractions`, `decimal`, `math`); results quoted in sections 7 and 17 |

The class split is a **heuristic text classification**, not a semantic proof; it exists to make the automatic-vs-bound split explicit and reproducible. Regenerate this record whenever `sequences.md` or its container changes (their SHA-256 values are embedded above).
